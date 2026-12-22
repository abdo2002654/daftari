import 'package:shared_preferences/shared_preferences.dart';

class OnboardingService {
  static const onboardingDoneKey = 'onboarding_done';

  Future<bool> isDone() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(onboardingDoneKey) ?? false;
  }

  Future<void> markDone() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(onboardingDoneKey, true);
  }
}
