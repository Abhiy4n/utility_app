import 'package:flutter/material.dart';

import 'app_lock.dart';
import 'lock_pads.dart';

const _primary = Color(0xFF2036BD);
const _text = Color(0xFF191C1D);
const _muted = Color(0xFF60616D);
const _bg = Color(0xFFF8F9FA);

class LockSetup {
  static Future<bool> enable(BuildContext context) async {
    final method = await showModalBottomSheet<LockMethod>(
      context: context,
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8D8DE),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Choose a lock',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.pin_rounded, color: _primary),
                  title: const Text('PIN'),
                  subtitle: const Text('A 4-digit passcode'),
                  onTap: () => Navigator.pop(context, LockMethod.pin),
                ),
                ListTile(
                  leading: const Icon(Icons.pattern_rounded, color: _primary),
                  title: const Text('Pattern'),
                  subtitle: const Text('Connect at least 4 dots'),
                  onTap: () => Navigator.pop(context, LockMethod.pattern),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (method == null) return false;
    if (!context.mounted) return false;
    final saved = method == LockMethod.pin
        ? await setPin(context)
        : await setPattern(context);
    if (!saved) return false;
    if (!context.mounted) return false;
    if (await AppLock.instance.canUseBiometrics()) {
      if (!context.mounted) return true;
      final useBio = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: const Text(
            'Use biometrics?',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'You can also unlock with the fingerprint or face already set up on this phone.',
            style: TextStyle(color: _muted, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Not now', style: TextStyle(color: _muted)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Enable',
                style: TextStyle(color: _primary, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
      if (useBio == true) {
        final ok = await AppLock.instance.authenticateBiometric(
          reason: 'Enable biometric unlock',
        );
        if (ok) await AppLock.instance.setBiometric(true);
      }
    }
    return true;
  }

  static Future<bool> setPin(BuildContext context) {
    return _open(
      context,
      child: const _CreatePinPage(),
    );
  }

  static Future<bool> setPattern(BuildContext context) {
    return _open(
      context,
      child: const _CreatePatternPage(),
    );
  }

  static Future<bool> verify(BuildContext context) {
    return _open(
      context,
      child: const _VerifyLockPage(),
    );
  }

  static Future<bool> _open(BuildContext context, {required Widget child}) {
    AppLock.instance.hold();
    return Navigator.of(context, rootNavigator: true)
        .push<bool>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => child,
          ),
        )
        .then((value) {
          AppLock.instance.release();
          return value ?? false;
        });
  }
}

class _CreatePinPage extends StatefulWidget {
  const _CreatePinPage();

  @override
  State<_CreatePinPage> createState() => _CreatePinPageState();
}

class _CreatePinPageState extends State<_CreatePinPage> {
  String? _first;
  String? _error;

  Future<bool> _onSubmit(String pin) async {
    if (_first == null) {
      setState(() {
        _first = pin;
        _error = null;
      });
      return true;
    }
    if (pin != _first) {
      setState(() {
        _first = null;
        _error = 'PINs did not match. Try again.';
      });
      return false;
    }
    await AppLock.instance.setPin(pin);
    if (mounted) Navigator.pop(context, true);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return _SetupScaffold(
      title: _first == null ? 'Create PIN' : 'Confirm PIN',
      subtitle: _first == null
          ? 'Choose a 4-digit PIN'
          : 'Enter the same PIN again',
      error: _error,
      child: PinPad(
        key: ValueKey(_first == null),
        onSubmit: _onSubmit,
      ),
    );
  }
}

class _CreatePatternPage extends StatefulWidget {
  const _CreatePatternPage();

  @override
  State<_CreatePatternPage> createState() => _CreatePatternPageState();
}

class _CreatePatternPageState extends State<_CreatePatternPage> {
  List<int>? _first;
  String? _error;

  Future<bool> _onComplete(List<int> pattern) async {
    if (pattern.length < 4) {
      setState(() => _error = 'Connect at least 4 dots');
      return false;
    }
    if (_first == null) {
      setState(() {
        _first = pattern;
        _error = null;
      });
      return true;
    }
    if (pattern.join('-') != _first!.join('-')) {
      setState(() {
        _first = null;
        _error = 'Patterns did not match. Try again.';
      });
      return false;
    }
    await AppLock.instance.setPattern(pattern);
    if (mounted) Navigator.pop(context, true);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return _SetupScaffold(
      title: _first == null ? 'Create pattern' : 'Confirm pattern',
      subtitle: _first == null
          ? 'Connect at least 4 dots'
          : 'Draw the same pattern again',
      error: _error,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: PatternPad(
          key: ValueKey(_first == null),
          onComplete: _onComplete,
          error: _error != null,
        ),
      ),
    );
  }
}

class _VerifyLockPage extends StatelessWidget {
  const _VerifyLockPage();

  @override
  Widget build(BuildContext context) {
    final usingPin = AppLock.instance.method == LockMethod.pin &&
        AppLock.instance.pinSet;
    return _SetupScaffold(
      title: 'Verify it is you',
      subtitle: usingPin ? 'Enter your PIN' : 'Draw your pattern',
      child: usingPin
          ? PinPad(
              onSubmit: (pin) async {
                final ok = await AppLock.instance.verifyPin(pin);
                if (ok && context.mounted) Navigator.pop(context, true);
                return ok;
              },
            )
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: PatternPad(
                onComplete: (pattern) async {
                  final ok = await AppLock.instance.verifyPattern(pattern);
                  if (ok && context.mounted) Navigator.pop(context, true);
                  return ok;
                },
              ),
            ),
    );
  }
}

class _SetupScaffold extends StatelessWidget {
  const _SetupScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
    this.error,
  });

  final String title;
  final String subtitle;
  final String? error;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        foregroundColor: _text,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(subtitle, style: const TextStyle(color: _muted, fontSize: 15)),
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(
                  error!,
                  style: const TextStyle(color: Color(0xFFD32F2F), fontSize: 13),
                ),
              ],
              const Spacer(),
              child,
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
