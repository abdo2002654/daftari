import 'package:daftari/features/onboarding/data/onboarding_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('onboarding completion defaults to false and persists', () async {
    final service = OnboardingService();

    expect(await service.isDone(), isFalse);

    await service.markDone();

    expect(await service.isDone(), isTrue);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool(OnboardingService.onboardingDoneKey), isTrue);
  });
}
