import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

enum LockMethod { pin, pattern }

class AppLock extends ChangeNotifier {
  AppLock._();

  static final AppLock instance = AppLock._();

  static const _pinHashKey = 'app_lock_pin_hash';
  static const _pinSaltKey = 'app_lock_pin_salt';
  static const _patternHashKey = 'app_lock_pattern_hash';
  static const _patternSaltKey = 'app_lock_pattern_salt';
  static const _biometricKey = 'app_lock_biometric';
  static const _methodKey = 'app_lock_method';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final LocalAuthentication _auth = LocalAuthentication();

  bool pinSet = false;
  bool patternSet = false;
  bool biometricEnabled = false;
  LockMethod method = LockMethod.pin;
  int _holdCount = 0;

  bool get isEnabled => pinSet || patternSet;
  bool get isHeld => _holdCount > 0;

  @visibleForTesting
  static bool skipLoad = false;

  void hold() => _holdCount++;

  void release() {
    if (_holdCount > 0) _holdCount--;
  }

  Future<void> load() async {
    if (skipLoad) return;
    try {
      final pinHash = await _storage
          .read(key: _pinHashKey)
          .timeout(const Duration(milliseconds: 400));
      final patternHash = await _storage.read(key: _patternHashKey);
      final biometric = await _storage.read(key: _biometricKey);
      final methodValue = await _storage.read(key: _methodKey);
      pinSet = pinHash != null && pinHash.isNotEmpty;
      patternSet = patternHash != null && patternHash.isNotEmpty;
      biometricEnabled = biometric == '1';
      method = methodValue == 'pattern' ? LockMethod.pattern : LockMethod.pin;
      if (method == LockMethod.pin && !pinSet && patternSet) {
        method = LockMethod.pattern;
      }
      if (method == LockMethod.pattern && !patternSet && pinSet) {
        method = LockMethod.pin;
      }
    } catch (_) {
      pinSet = false;
      patternSet = false;
      biometricEnabled = false;
    }
    notifyListeners();
  }

  Future<bool> canUseBiometrics() async {
    try {
      if (!await _auth.isDeviceSupported()) return false;
      return await _auth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric({required String reason}) async {
    hold();
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    } finally {
      release();
    }
  }

  Future<void> setPin(String pin) async {
    final salt = _salt();
    await _storage.write(key: _pinSaltKey, value: salt);
    await _storage.write(key: _pinHashKey, value: _hash(pin, salt));
    await _storage.write(key: _methodKey, value: 'pin');
    pinSet = true;
    method = LockMethod.pin;
    notifyListeners();
  }

  Future<void> setPattern(List<int> pattern) async {
    final salt = _salt();
    final secret = pattern.join('-');
    await _storage.write(key: _patternSaltKey, value: salt);
    await _storage.write(key: _patternHashKey, value: _hash(secret, salt));
    await _storage.write(key: _methodKey, value: 'pattern');
    patternSet = true;
    method = LockMethod.pattern;
    notifyListeners();
  }

  Future<void> setMethod(LockMethod next) async {
    if (next == LockMethod.pin && !pinSet) return;
    if (next == LockMethod.pattern && !patternSet) return;
    method = next;
    await _storage.write(
      key: _methodKey,
      value: next == LockMethod.pattern ? 'pattern' : 'pin',
    );
    notifyListeners();
  }

  Future<void> setBiometric(bool enabled) async {
    biometricEnabled = enabled && isEnabled;
    await _storage.write(key: _biometricKey, value: biometricEnabled ? '1' : '0');
    notifyListeners();
  }

  Future<bool> verifyPin(String pin) async {
    final hash = await _storage.read(key: _pinHashKey);
    final salt = await _storage.read(key: _pinSaltKey);
    if (hash == null || salt == null) return false;
    return _hash(pin, salt) == hash;
  }

  Future<bool> verifyPattern(List<int> pattern) async {
    final hash = await _storage.read(key: _patternHashKey);
    final salt = await _storage.read(key: _patternSaltKey);
    if (hash == null || salt == null) return false;
    return _hash(pattern.join('-'), salt) == hash;
  }

  Future<void> disable() async {
    await _storage.delete(key: _pinHashKey);
    await _storage.delete(key: _pinSaltKey);
    await _storage.delete(key: _patternHashKey);
    await _storage.delete(key: _patternSaltKey);
    await _storage.delete(key: _biometricKey);
    await _storage.delete(key: _methodKey);
    pinSet = false;
    patternSet = false;
    biometricEnabled = false;
    method = LockMethod.pin;
    notifyListeners();
  }

  String _salt() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _hash(String secret, String salt) {
    return sha256.convert(utf8.encode('$salt::$secret')).toString();
  }
}
