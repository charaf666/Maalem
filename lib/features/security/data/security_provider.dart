import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

// ─── State ────────────────────────────────────────────────────────────────────
class SecurityState {
  final bool isLockEnabled;
  final bool isBiometricEnabled;
  final bool isAuthenticated;
  final bool hasMasterPassword;
  final List<BiometricType> availableBiometrics;

  const SecurityState({
    this.isLockEnabled = false,
    this.isBiometricEnabled = false,
    this.isAuthenticated = false,
    this.hasMasterPassword = false,
    this.availableBiometrics = const [],
  });

  SecurityState copyWith({
    bool? isLockEnabled,
    bool? isBiometricEnabled,
    bool? isAuthenticated,
    bool? hasMasterPassword,
    List<BiometricType>? availableBiometrics,
  }) {
    return SecurityState(
      isLockEnabled: isLockEnabled ?? this.isLockEnabled,
      isBiometricEnabled: isBiometricEnabled ?? this.isBiometricEnabled,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      hasMasterPassword: hasMasterPassword ?? this.hasMasterPassword,
      availableBiometrics: availableBiometrics ?? this.availableBiometrics,
    );
  }

  bool get isBiometricAvailable => availableBiometrics.isNotEmpty;
}

// ─── Notifier ─────────────────────────────────────────────────────────────────
class SecurityNotifier extends AsyncNotifier<SecurityState> {
  static const _storage = FlutterSecureStorage();
  final _auth = LocalAuthentication();

  @override
  Future<SecurityState> build() async {
    final lockStr = await _storage.read(key: 'app_lock_enabled');
    final bioStr = await _storage.read(key: 'biometrics_enabled');
    final authStr = await _storage.read(key: 'auth_enabled'); // For backwards compatibility
    final passHash = await _storage.read(key: 'master_pass');

    List<BiometricType> biometrics = [];
    try {
      final canCheck = await _auth.canCheckBiometrics;
      if (canCheck) {
        biometrics = await _auth.getAvailableBiometrics();
      }
    } catch (_) {}

    // Migrations or backwards-compatibility fallbacks
    bool isLockEnabled = false;
    bool isBiometricEnabled = false;

    if (lockStr != null) {
      isLockEnabled = lockStr == 'true';
    } else if (authStr != null) {
      isLockEnabled = authStr == 'true';
    }

    if (bioStr != null) {
      isBiometricEnabled = bioStr == 'true';
    } else if (authStr != null) {
      isBiometricEnabled = authStr == 'true';
    }

    final hasMasterPassword = passHash != null && passHash.isNotEmpty;

    return SecurityState(
      isLockEnabled: isLockEnabled,
      isBiometricEnabled: isBiometricEnabled,
      isAuthenticated: !isLockEnabled,
      hasMasterPassword: hasMasterPassword,
      availableBiometrics: biometrics,
    );
  }

  // ── Password ──────────────────────────────────────────────────────────────
  String _hash(String raw) => sha256.convert(utf8.encode(raw)).toString();

  Future<void> setMasterPassword(String password) async {
    await _storage.write(key: 'master_pass', value: _hash(password));
    state = AsyncData(state.value!.copyWith(hasMasterPassword: true));
  }

  Future<bool> verifyMasterPassword(String password) async {
    final stored = await _storage.read(key: 'master_pass');
    if (stored == null) return false;
    return _hash(password) == stored;
  }

  Future<bool> changeMasterPassword({
    required String current,
    required String newPassword,
  }) async {
    final valid = await verifyMasterPassword(current);
    if (!valid) return false;
    await setMasterPassword(newPassword);
    return true;
  }

  // ── Lock & Biometrics Toggles ──────────────────────────────────────────────
  Future<bool> toggleLockEnabled(bool enabled) async {
    if (enabled) {
      final hasPass = state.value?.hasMasterPassword ?? false;
      if (!hasPass) return false;
    }
    await _storage.write(key: 'app_lock_enabled', value: enabled.toString());
    state = AsyncData(state.value!.copyWith(
      isLockEnabled: enabled,
      isAuthenticated: !enabled,
    ));
    return true;
  }

  Future<bool> toggleBiometricEnabled(bool enabled) async {
    if (enabled) {
      try {
        final canAuthenticate = await _auth.isDeviceSupported();
        if (!canAuthenticate) return false;

        final ok = await _auth.authenticate(
          localizedReason: 'تحقق من هويتك لتفعيل الحماية البيومترية',
        );
        if (!ok) return false;
      } catch (_) {
        return false;
      }
    }
    await _storage.write(key: 'biometrics_enabled', value: enabled.toString());
    state = AsyncData(state.value!.copyWith(isBiometricEnabled: enabled));
    return true;
  }

  Future<bool> authenticateSession() async {
    if (state.value == null || !state.value!.isLockEnabled) return true;
    if (!state.value!.isBiometricEnabled) return false; // PIN only, don't run local auth automatically

    try {
      final ok = await _auth.authenticate(
        localizedReason: 'تحقق من هويتك للدخول إلى التطبيق',
      );
      if (ok) {
        state = AsyncData(state.value!.copyWith(isAuthenticated: true));
        return true;
      }
    } catch (_) {}
    return false;
  }

  void authenticateWithMasterPassword() {
    state = AsyncData(state.value!.copyWith(isAuthenticated: true));
  }

  // ── Recovery Question & Reset ─────────────────────────────────────────────
  Future<void> setRecoveryQuestion(String question, String answer) async {
    await _storage.write(key: 'recovery_question', value: question);
    await _storage.write(key: 'recovery_answer', value: answer.trim().toLowerCase());
  }

  Future<String?> getRecoveryQuestion() async {
    return await _storage.read(key: 'recovery_question');
  }

  Future<bool> verifyRecoveryAnswer(String answer) async {
    final stored = await _storage.read(key: 'recovery_answer');
    if (stored == null) return false;
    return answer.trim().toLowerCase() == stored;
  }

  Future<void> resetPasscodeAndUnlock() async {
    await _storage.delete(key: 'master_pass');
    await _storage.delete(key: 'recovery_question');
    await _storage.delete(key: 'recovery_answer');
    await _storage.write(key: 'app_lock_enabled', value: 'false');
    await _storage.write(key: 'biometrics_enabled', value: 'false');
    state = AsyncData(state.value!.copyWith(
      hasMasterPassword: false,
      isLockEnabled: false,
      isBiometricEnabled: false,
      isAuthenticated: true,
    ));
  }

  // ── Wipe ──────────────────────────────────────────────────────────────────
  Future<void> wipeAllData() async {
    await _storage.deleteAll();
    state = AsyncData(const SecurityState());
  }
}

final securityProvider =
    AsyncNotifierProvider<SecurityNotifier, SecurityState>(SecurityNotifier.new);
