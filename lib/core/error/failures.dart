/// Typed domain failures for Clean Architecture error boundaries.
sealed class KairoFailure {
  const KairoFailure(this.userFriendlyMessage);

  /// Plain-English message safe to display directly to absolute beginners.
  final String userFriendlyMessage;
}

final class MarketFeedFailure extends KairoFailure {
  const MarketFeedFailure([
    super.userFriendlyMessage =
        'We could not reach the live market feed right now. Your personal data is safe on this device.',
  ]);
}

final class LocalAiInferenceFailure extends KairoFailure {
  const LocalAiInferenceFailure([
    super.userFriendlyMessage =
        'Kairo’s on-device AI needed a moment to catch its breath. Please tap refresh.',
  ]);
}
