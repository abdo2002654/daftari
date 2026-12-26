import 'package:shared_preferences/shared_preferences.dart';

enum StartTabPreference { merchants, customers, lastUsed }

abstract final class StartTabService {
  static const preferenceKey = 'start_tab';
  static const lastUsedKey = 'last_used_tab';
  static const onboardingChoiceKey = 'onboarding_ledger_choice';

  static Future<StartTabPreference> getPreference() async {
    final preferences = await SharedPreferences.getInstance();
    return switch (preferences.getString(preferenceKey)) {
      'customers' => StartTabPreference.customers,
      'merchants' => StartTabPreference.merchants,
      _ => StartTabPreference.lastUsed,
    };
  }

  static Future<void> setPreference(StartTabPreference preference) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(preferenceKey, switch (preference) {
      StartTabPreference.customers => 'customers',
      StartTabPreference.merchants => 'merchants',
      StartTabPreference.lastUsed => 'last_used',
    });
  }

  static Future<int> initialTabIndex() async {
    final preference = await getPreference();
    final preferences = await SharedPreferences.getInstance();
    if (preference == StartTabPreference.merchants) return 0;
    if (preference == StartTabPreference.customers) return 1;
    return preferences.getString(lastUsedKey) == 'customers' ? 1 : 0;
  }

  static Future<void> saveLastUsedTab(int index) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      lastUsedKey,
      index == 1 ? 'customers' : 'merchants',
    );
  }

  static Future<void> setOnboardingChoice(String choice) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(onboardingChoiceKey, choice);
    if (choice == 'customers') {
      await setPreference(StartTabPreference.customers);
    } else if (choice == 'merchants') {
      await setPreference(StartTabPreference.merchants);
    } else if (choice == 'both') {
      await setPreference(StartTabPreference.lastUsed);
    }
  }
}
