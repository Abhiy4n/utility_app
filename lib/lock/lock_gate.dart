import 'package:flutter/material.dart';

import 'app_lock.dart';
import 'lock_screen.dart';

class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  bool _ready = false;
  bool _locked = false;
  bool _lockOnResume = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppLock.instance.addListener(_onLockChanged);
    if (AppLock.skipLoad) {
      _ready = true;
    } else {
      _bootstrap();
    }
  }

  Future<void> _bootstrap() async {
    await AppLock.instance.load();
    if (!mounted) return;
    setState(() {
      _locked = AppLock.instance.isEnabled;
      _ready = true;
    });
  }

  void _onLockChanged() {
    if (!mounted) return;
    if (!AppLock.instance.isEnabled && _locked) {
      setState(() => _locked = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!AppLock.instance.isEnabled || AppLock.instance.isHeld) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _lockOnResume = true;
    }
    if (state == AppLifecycleState.resumed && _lockOnResume) {
      _lockOnResume = false;
      if (!_locked) setState(() => _locked = true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppLock.instance.removeListener(_onLockChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return widget.child;
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_locked && AppLock.instance.isEnabled)
          LockScreen(onUnlocked: () => setState(() => _locked = false)),
      ],
    );
  }
}
