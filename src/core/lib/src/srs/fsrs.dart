import 'dart:math' as math;

import 'package:meta/meta.dart';

import 'civil_date.dart';

enum FsrsRating {
  again(1),
  hard(2),
  good(3),
  easy(4);

  const FsrsRating(this.value);
  final int value;

  static FsrsRating fromValue(int value) {
    return FsrsRating.values.firstWhere(
      (r) => r.value == value,
      orElse: () =>
          throw ArgumentError.value(value, 'value', 'Invalid FSRS rating'),
    );
  }
}

enum FsrsCardState {
  newCard,
  learning,
  review,
  relearning,
}

@immutable
class FsrsCard {
  const FsrsCard({
    required this.itemId,
    required this.state,
    required this.stability,
    required this.difficulty,
    required this.reps,
    required this.lapses,
    required this.lastReviewDate,
    required this.dueDate,
  });

  factory FsrsCard.initial(String itemId, {CivilDate? availableOn}) {
    final anchor = availableOn ?? CivilDate(1970, 1, 1);
    return FsrsCard(
      itemId: itemId,
      state: FsrsCardState.newCard,
      stability: 0.0,
      difficulty: 0.0,
      reps: 0,
      lapses: 0,
      lastReviewDate: null,
      dueDate: anchor,
    );
  }

  final String itemId;
  final FsrsCardState state;
  final double stability;
  final double difficulty;
  final int reps;
  final int lapses;
  final CivilDate? lastReviewDate;
  final CivilDate dueDate;
}

/// Pure Dart implementation of FSRS-5 (DSR model, 19 default weights).
class FsrsEngine {
  FsrsEngine({
    this.desiredRetention = 0.9,
    this.maximumIntervalDays = 36500,
    List<double>? weights,
  }) : w = List<double>.unmodifiable(weights ?? defaultWeights) {
    if (w.length != 19) {
      throw ArgumentError.value(
          w.length, 'weights', 'FSRS-5 requires 19 weights');
    }
  }

  // Official FSRS-5 default parameters.
  static const List<double> defaultWeights = <double>[
    0.40255,
    1.18385,
    3.173,
    15.69105,
    7.1949,
    0.5345,
    1.4604,
    0.0046,
    1.54575,
    0.1192,
    1.01925,
    1.9395,
    0.11,
    0.29605,
    2.2698,
    0.2315,
    2.9898,
    0.51655,
    0.6621,
  ];

  static const double _decay = -0.5;
  static const double _factor = 19.0 / 81.0;

  final double desiredRetention;
  final int maximumIntervalDays;
  final List<double> w;

  FsrsCard review(
    FsrsCard card,
    FsrsRating rating, {
    required CivilDate reviewedOn,
  }) {
    final isFirstReview = card.reps == 0 || card.lastReviewDate == null;
    if (isFirstReview) {
      final s0 = _initialStability(rating);
      final d0 = _initialDifficulty(rating);
      // Newly learned items always return on D+1 before spacing out so
      // short-term studio recall does not skip straight to 3+ days.
      const interval = 1;
      return FsrsCard(
        itemId: card.itemId,
        state: rating == FsrsRating.again
            ? FsrsCardState.learning
            : FsrsCardState.review,
        stability: s0,
        difficulty: d0,
        reps: 1,
        lapses: 0,
        lastReviewDate: reviewedOn,
        dueDate: reviewedOn.addDays(interval),
      );
    }

    // Clamp negative elapsed days so clock rollbacks never produce NaN.
    final elapsedDays = math.max(0, reviewedOn.daysSince(card.lastReviewDate!));
    final nextD = _nextDifficulty(card.difficulty, rating);

    double nextS;
    var nextLapses = card.lapses;
    FsrsCardState nextState;

    if (elapsedDays == 0) {
      nextS = _shortTermStability(card.stability, rating);
      nextState = rating == FsrsRating.again
          ? FsrsCardState.relearning
          : FsrsCardState.review;
      if (rating == FsrsRating.again && card.state == FsrsCardState.review) {
        nextLapses += 1;
      }
    } else {
      final r = retrievability(
          elapsedDays: elapsedDays.toDouble(), stability: card.stability);
      if (rating == FsrsRating.again) {
        nextS = _forgetStability(card.difficulty, card.stability, r);
        nextLapses += 1;
        nextState = FsrsCardState.relearning;
      } else {
        nextS = _recallStability(card.difficulty, card.stability, r, rating);
        nextState = FsrsCardState.review;
      }
    }

    nextS = math.max(0.1, nextS);
    // Same-day follow-ups (e.g. Studio -> Batch Fixation or intra-session
    // requeue after a lapse) must never push a D+1 card past tomorrow.
    final sameDayPinnedToTomorrow =
        elapsedDays == 0 && card.dueDate <= reviewedOn.addDays(1);
    final interval = (rating == FsrsRating.again || sameDayPinnedToTomorrow)
        ? 1
        : _nextIntervalDays(nextS);

    return FsrsCard(
      itemId: card.itemId,
      state: nextState,
      stability: nextS,
      difficulty: nextD,
      reps: card.reps + 1,
      lapses: nextLapses,
      lastReviewDate: reviewedOn,
      dueDate: reviewedOn.addDays(interval),
    );
  }

  double retrievability(
      {required double elapsedDays, required double stability}) {
    if (stability <= 0) {
      return 0.0;
    }
    return math.pow(1.0 + _factor * elapsedDays / stability, _decay).toDouble();
  }

  double _initialStability(FsrsRating rating) =>
      math.max(0.1, w[rating.value - 1]);

  double _initialDifficulty(FsrsRating rating) {
    final raw = w[4] - math.exp(w[5] * (rating.value - 1)) + 1.0;
    return raw.clamp(1.0, 10.0);
  }

  double _nextDifficulty(double currentD, FsrsRating rating) {
    final delta = -w[6] * (rating.value - 3);
    final linearDamping = delta * (10.0 - currentD) / 9.0;
    final d0Easy = _initialDifficulty(FsrsRating.easy);
    final meanReverted =
        w[7] * d0Easy + (1.0 - w[7]) * (currentD + linearDamping);
    return meanReverted.clamp(1.0, 10.0);
  }

  double _shortTermStability(double stability, FsrsRating rating) {
    return stability * math.exp(w[17] * (rating.value - 3 + w[18]));
  }

  double _recallStability(double d, double s, double r, FsrsRating rating) {
    final hardPenalty = rating == FsrsRating.hard ? w[15] : 1.0;
    final easyBonus = rating == FsrsRating.easy ? w[16] : 1.0;
    final growth = math.exp(w[8]) *
        (11.0 - d) *
        math.pow(s, -w[9]) *
        (math.exp((1.0 - r) * w[10]) - 1.0) *
        hardPenalty *
        easyBonus;
    return s * (1.0 + growth);
  }

  double _forgetStability(double d, double s, double r) {
    final candidate = w[11] *
        math.pow(d, -w[12]) *
        (math.pow(s + 1.0, w[13]) - 1.0) *
        math.exp((1.0 - r) * w[14]);
    return math.min(candidate, s);
  }

  int _nextIntervalDays(double stability) {
    final raw = (stability / _factor) *
        (math.pow(desiredRetention, 1.0 / _decay) - 1.0);
    return raw.round().clamp(1, maximumIntervalDays);
  }
}
