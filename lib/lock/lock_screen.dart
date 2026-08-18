import 'package:flutter/material.dart';

import 'app_lock.dart';
import 'lock_pads.dart';

const _primary = Color(0xFF2036BD);
const _text = Color(0xFF191C1D);
const _muted = Color(0xFF60616D);

class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  late LockMethod _method;
  String? _error;
  bool _bioTried = false;

  @override
  void initState() {
    super.initState();
    _method = AppLock.instance.method;
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
  }

  Future<void> _tryBiometric() async {
    if (_bioTried || !AppLock.instance.biometricEnabled) return;
    _bioTried = true;
    final ok = await AppLock.instance.authenticateBiometric(
      reason: 'Unlock Finance Tracker',
    );
    if (!mounted) return;
    if (ok) widget.onUnlocked();
  }

  Future<bool> _submitPin(String pin) async {
    final ok = await AppLock.instance.verifyPin(pin);
    if (!ok) {
      setState(() => _error = 'Wrong PIN');
    } else {
      widget.onUnlocked();
    }
    return ok;
  }

  Future<bool> _submitPattern(List<int> pattern) async {
    final ok = await AppLock.instance.verifyPattern(pattern);
    if (!ok) {
      setState(() => _error = 'Wrong pattern');
    } else {
      widget.onUnlocked();
    }
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    final lock = AppLock.instance;
    final canSwitch = lock.pinSet && lock.patternSet;
    final usingPin = _method == LockMethod.pin && lock.pinSet;

    return Material(
      color: const Color(0xFFF8F9FA),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8EBFF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.lock_rounded, color: _primary, size: 30),
              ),
              const SizedBox(height: 18),
              const Text(
                'Unlock',
                style: TextStyle(
                  color: _text,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                usingPin ? 'Enter your PIN' : 'Draw your pattern',
                style: const TextStyle(color: _muted, fontSize: 15),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(color: Color(0xFFD32F2F), fontSize: 13),
                ),
              ],
              const Spacer(),
              if (usingPin)
                PinPad(onSubmit: _submitPin)
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: PatternPad(
                    onComplete: _submitPattern,
                    error: _error != null,
                  ),
                ),
              const Spacer(),
              if (lock.biometricEnabled)
                TextButton.icon(
                  onPressed: () {
                    _bioTried = false;
                    _tryBiometric();
                  },
                  icon: const Icon(Icons.fingerprint_rounded, color: _primary),
                  label: const Text(
                    'Use biometrics',
                    style: TextStyle(
                      color: _primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (canSwitch)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _error = null;
                      _method = usingPin ? LockMethod.pattern : LockMethod.pin;
                    });
                  },
                  child: Text(
                    usingPin ? 'Use pattern instead' : 'Use PIN instead',
                    style: const TextStyle(
                      color: _muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
