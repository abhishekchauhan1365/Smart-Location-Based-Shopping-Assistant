import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_shopping_assistant/core/providers/app_bootstrap_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppBootstrapNotifier', () {
    test(
      'starts with onboarding incomplete and persists completion',
      () async {
        SharedPreferences.setMockInitialValues({});
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final initial = await container.read(appBootstrapProvider.future);
        expect(initial.onboardingCompleted, isFalse);
        expect(initial.previewSessionActive, isFalse);

        await container
            .read(appBootstrapProvider.notifier)
            .completeOnboarding();
        final afterOnboarding = container.read(appBootstrapProvider).value;
        expect(afterOnboarding?.onboardingCompleted, isTrue);

        // Recreate container to verify persistence across restarts.
        final restartedContainer = ProviderContainer();
        addTearDown(restartedContainer.dispose);
        final restartedState = await restartedContainer.read(
          appBootstrapProvider.future,
        );
        expect(restartedState.onboardingCompleted, isTrue);
      },
    );

    test('toggles preview session and resets onboarding cleanly', () async {
      SharedPreferences.setMockInitialValues({'onboarding_completed': true});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(appBootstrapProvider.future);
      final notifier = container.read(appBootstrapProvider.notifier);

      notifier.enterPreviewShell();
      expect(
        container.read(appBootstrapProvider).value?.previewSessionActive,
        isTrue,
      );

      notifier.exitPreviewShell();
      expect(
        container.read(appBootstrapProvider).value?.previewSessionActive,
        isFalse,
      );

      await notifier.resetOnboarding();
      expect(
        container.read(appBootstrapProvider).value?.onboardingCompleted,
        isFalse,
      );
    });
  });
}
