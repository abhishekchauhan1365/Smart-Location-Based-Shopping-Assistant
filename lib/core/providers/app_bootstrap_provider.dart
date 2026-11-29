import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kOnboardingCompletedKey = 'onboarding_completed';

/// Holds app startup flags used for route guards before Firebase Auth is wired in Phase 2.
class AppBootstrapState {
  const AppBootstrapState({
    required this.onboardingCompleted,
    required this.previewSessionActive,
  });

  final bool onboardingCompleted;
  final bool previewSessionActive;

  AppBootstrapState copyWith({
    bool? onboardingCompleted,
    bool? previewSessionActive,
  }) {
    return AppBootstrapState(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      previewSessionActive: previewSessionActive ?? this.previewSessionActive,
    );
  }
}

/// Provides access to SharedPreferences (overridden in tests when needed).
final sharedPreferencesProvider = FutureProvider<SharedPreferences>((
  ref,
) async {
  return SharedPreferences.getInstance();
});

/// Controls onboarding persistence and Phase 1 UI preview session access.
class AppBootstrapNotifier extends AsyncNotifier<AppBootstrapState> {
  @override
  Future<AppBootstrapState> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    final completed = prefs.getBool(_kOnboardingCompletedKey) ?? false;
    return AppBootstrapState(
      onboardingCompleted: completed,
      previewSessionActive: false,
    );
  }

  /// Marks onboarding complete and persists the flag locally across restarts.
  Future<void> completeOnboarding() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setBool(_kOnboardingCompletedKey, true);
    final current = state.value;
    state = AsyncData(
      AppBootstrapState(
        onboardingCompleted: true,
        previewSessionActive: current?.previewSessionActive ?? false,
      ),
    );
  }

  /// Resets onboarding status so the user can replay the welcome tour.
  Future<void> resetOnboarding() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setBool(_kOnboardingCompletedKey, false);
    state = const AsyncData(
      AppBootstrapState(onboardingCompleted: false, previewSessionActive: false),
    );
  }

  /// Enters the Phase 1 UI shell preview without simulating fake backend authentication.
  void enterPreviewShell() {
    final current = state.value;
    state = AsyncData(
      AppBootstrapState(
        onboardingCompleted: current?.onboardingCompleted ?? true,
        previewSessionActive: true,
      ),
    );
  }

  /// Exits the Phase 1 UI shell back to the login screen.
  void exitPreviewShell() {
    final current = state.value;
    state = AsyncData(
      AppBootstrapState(
        onboardingCompleted: current?.onboardingCompleted ?? true,
        previewSessionActive: false,
      ),
    );
  }
}

final appBootstrapProvider =
    AsyncNotifierProvider<AppBootstrapNotifier, AppBootstrapState>(
      AppBootstrapNotifier.new,
    );
