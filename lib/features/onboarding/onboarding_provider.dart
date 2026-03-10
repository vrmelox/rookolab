import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kOnboardingDone = 'onboarding_done';

/// Valeur initiale injectée depuis main() avant runApp
final onboardingDoneProvider = Provider<bool>((ref) => false);

/// Notifier pour marquer l'onboarding comme terminé
class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(onboardingDoneProvider);

  Future<void> markDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingDone, true);
    state = true;
  }
}

final onboardingNotifierProvider =
    NotifierProvider<OnboardingNotifier, bool>(OnboardingNotifier.new);
