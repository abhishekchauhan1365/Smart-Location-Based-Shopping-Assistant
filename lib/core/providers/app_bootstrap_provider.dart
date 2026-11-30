import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kOnboardingCompletedKey = 'onboarding_completed';

/// Holds local startup flags used alongside Firebase Auth session state.
class AppBootstrapState {
  const AppBootstrapState({required this.onboardingCompleted});

  final bool onboardingCompleted;
}

/// Provides access to SharedPreferences (overridden in tests when needed).
final sharedPreferencesProvider = FutureProvider<SharedPreferences>((
  ref,
) async {
  return SharedPreferences.getInstance();
});

/// Controls local onboarding persistence across app launches.
class AppBootstrapNotifier extends AsyncNotifier<AppBootstrapState> {
  @override
  Future<AppBootstrapState> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    final completed = prefs.getBool(_kOnboardingCompletedKey) ?? false;
    return AppBootstrapState(onboardingCompleted: completed);
  }

  /// Marks onboarding complete and persists the flag locally across restarts.
  Future<void> completeOnboarding() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setBool(_kOnboardingCompletedKey, true);
    state = const AsyncData(AppBootstrapState(onboardingCompleted: true));
  }

  /// Resets onboarding status so the user can replay the welcome tour.
  Future<void> resetOnboarding() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setBool(_kOnboardingCompletedKey, false);
    state = const AsyncData(AppBootstrapState(onboardingCompleted: false));
  }
}

final appBootstrapProvider =
    AsyncNotifierProvider<AppBootstrapNotifier, AppBootstrapState>(
      AppBootstrapNotifier.new,
    );
