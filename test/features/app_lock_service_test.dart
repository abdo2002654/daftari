import 'package:daftari/features/app_lock/data/app_lock_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('enables lock and stores its delay without app credentials', () async {
    final service = AppLockService();
    await service.enable(delaySeconds: 30);

    expect(await service.isEnabled(), isTrue);
    expect(await service.lockDelaySeconds(), 30);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getKeys(), isNot(contains('app_lock_pin_hash')));
    expect(preferences.getKeys(), isNot(contains('app_lock_pin_salt')));
  });

  test(
    'removes legacy PIN and biometric preferences when reading lock',
    () async {
      SharedPreferences.setMockInitialValues({
        AppLockService.enabledKey: true,
        'app_lock_pin_hash': 'old-hash',
        'app_lock_pin_salt': 'old-salt',
        'app_lock_biometrics_enabled': true,
      });

      final service = AppLockService();
      expect(await service.isEnabled(), isTrue);

      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getString('app_lock_pin_hash'), isNull);
      expect(preferences.getString('app_lock_pin_salt'), isNull);
      expect(preferences.getBool('app_lock_biometrics_enabled'), isNull);
    },
  );

  test('lock delay can be updated and lock disabled', () async {
    final service = AppLockService();
    await service.enable(delaySeconds: 30);

    await service.setDelay(300);
    expect(await service.lockDelaySeconds(), 300);

    await service.disable();
    expect(await service.isEnabled(), isFalse);
  });
}
