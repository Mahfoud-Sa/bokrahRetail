import 'package:shared_preferences/shared_preferences.dart';

const String kHasCompletedAppOnboardingKey = 'has_completed_app_onboarding';

/// Local persistence for tracking whether the interactive app onboarding tour
/// has already been shown on first launch.
abstract class OnboardingLocalDataSource {
  bool hasCompletedOnboarding();
  Future<void> markOnboardingCompleted();
  Future<void> resetOnboarding();
}

class OnboardingLocalDataSourceImpl implements OnboardingLocalDataSource {
  final SharedPreferences _sharedPreferences;

  const OnboardingLocalDataSourceImpl({
    required SharedPreferences sharedPreferences,
  }) : _sharedPreferences = sharedPreferences;

  @override
  bool hasCompletedOnboarding() {
    return _sharedPreferences.getBool(kHasCompletedAppOnboardingKey) ?? false;
  }

  @override
  Future<void> markOnboardingCompleted() async {
    await _sharedPreferences.setBool(kHasCompletedAppOnboardingKey, true);
  }

  @override
  Future<void> resetOnboarding() async {
    await _sharedPreferences.remove(kHasCompletedAppOnboardingKey);
  }
}
