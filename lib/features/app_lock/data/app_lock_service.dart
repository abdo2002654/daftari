import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLockService {
  static const enabledKey = 'app_lock_enabled';
  static const delayKey = 'app_lock_delay_seconds';
  static const _legacyBiometricKey = 'app_lock_biometrics_enabled';
  static const _legacyPinHashKey = 'app_lock_pin_hash';
  static const _legacyPinSaltKey = 'app_lock_pin_salt';
  static const _channel = MethodChannel('daftari/app_lock');

  Future<bool> isEnabled() async {
    final preferences = await SharedPreferences.getInstance();
    await _removeLegacyCredentials(preferences);
    return preferences.getBool(enabledKey) ?? false;
  }

  Future<int> lockDelaySeconds() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getInt(delayKey) ?? 0;
  }

  Future<void> enable({int delaySeconds = 0}) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(enabledKey, true);
    await preferences.setInt(delayKey, delaySeconds);
    await _removeLegacyCredentials(preferences);
    await setTaskSwitcherProtection(true);
  }

  Future<void> disable() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(enabledKey, false);
    await _removeLegacyCredentials(preferences);
    await setTaskSwitcherProtection(false);
  }

  Future<void> setDelay(int delaySeconds) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(delayKey, delaySeconds);
  }

  Future<bool> authenticateDevice({required String reason}) {
    return LocalAuthentication().authenticate(
      localizedReason: reason,
      biometricOnly: false,
      persistAcrossBackgrounding: true,
    );
  }

  Future<void> setTaskSwitcherProtection(bool enabled) async {
    try {
      await _channel.invokeMethod<void>('setSecureWindow', {
        'enabled': enabled,
      });
    } on MissingPluginException {
      // Other platforms do not expose Android's FLAG_SECURE mechanism.
    } on PlatformException {
      // Locking remains active through the Flutter lock overlay.
    }
  }

  Future<void> _removeLegacyCredentials(SharedPreferences preferences) async {
    await preferences.remove(_legacyBiometricKey);
    await preferences.remove(_legacyPinHashKey);
    await preferences.remove(_legacyPinSaltKey);
  }
}
