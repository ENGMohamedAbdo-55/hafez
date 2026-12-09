import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Abstraction for secure local PIN storage and biometric authentication.
abstract class SecurityGateway {
  Future<bool> hasPin();
  Future<void> setPin(String pin);
  Future<bool> verifyPin(String pin);
  Future<void> clearPin();
  Future<bool> isBiometricAvailable();
  Future<bool> authenticateWithBiometrics({required String localizedReason});
}

class SecurityService implements SecurityGateway {
  SecurityService({
    FlutterSecureStorage? secureStorage,
    LocalAuthentication? localAuth,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _localAuth = localAuth ?? LocalAuthentication();

  final FlutterSecureStorage _secureStorage;
  final LocalAuthentication _localAuth;

  static const String _pinHashKey = 'hafez_pin_hash_v1';
  static const String _pinSaltKey = 'hafez_pin_salt_v1';

  @override
  Future<bool> hasPin() async {
    try {
      final hash = await _secureStorage.read(key: _pinHashKey);
      return hash != null && hash.isNotEmpty;
    } catch (e) {
      debugPrint('SecurityService.hasPin error: $e');
      return false;
    }
  }

  @override
  Future<void> setPin(String pin) async {
    final saltBytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    final salt = base64Encode(saltBytes);
    final hash = _hashPin(pin, salt);
    await _secureStorage.write(key: _pinSaltKey, value: salt);
    await _secureStorage.write(key: _pinHashKey, value: hash);
  }

  @override
  Future<bool> verifyPin(String pin) async {
    try {
      final salt = await _secureStorage.read(key: _pinSaltKey);
      final storedHash = await _secureStorage.read(key: _pinHashKey);
      if (salt == null || storedHash == null) return false;
      final candidate = _hashPin(pin, salt);
      return _constantTimeEquals(candidate, storedHash);
    } catch (e) {
      debugPrint('SecurityService.verifyPin error: $e');
      return false;
    }
  }

  @override
  Future<void> clearPin() async {
    try {
      await _secureStorage.delete(key: _pinHashKey);
      await _secureStorage.delete(key: _pinSaltKey);
    } catch (e) {
      debugPrint('SecurityService.clearPin error: $e');
    }
  }

  @override
  Future<bool> isBiometricAvailable() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      if (!supported && !canCheck) return false;
      final enrolled = await _localAuth.getAvailableBiometrics();
      return enrolled.isNotEmpty || supported;
    } catch (e) {
      debugPrint('SecurityService.isBiometricAvailable error: $e');
      return false;
    }
  }

  @override
  Future<bool> authenticateWithBiometrics({
    required String localizedReason,
  }) async {
    try {
      return await _localAuth.authenticate(
        localizedReason: localizedReason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } catch (e) {
      debugPrint('SecurityService.authenticateWithBiometrics error: $e');
      return false;
    }
  }

  String _hashPin(String pin, String salt) {
    final bytes = utf8.encode('$salt:$pin');
    return sha256.convert(bytes).toString();
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
