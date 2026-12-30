import '../../data/models/activity.dart';
import '../utils/date_utils.dart';

class EasterEggMonthUnlock {
  const EasterEggMonthUnlock({
    required this.monthIndex,
    required this.monthStart,
    required this.eggDate,
    required this.title,
    required this.unlocked,
  });

  final int monthIndex;
  final DateTime monthStart;
  final DateTime eggDate;
  final String title;
  final bool unlocked;
}

class EasterEggProgress {
  const EasterEggProgress({
    required this.eligible,
    required this.targetCount,
    required this.unlockedCount,
    required this.unlockedTitles,
    required this.metaTrophyUnlocked,
    required this.months,
  });

  final bool eligible;
  final int targetCount;
  final int unlockedCount;
  final List<String> unlockedTitles;
  final bool metaTrophyUnlocked;
  final List<EasterEggMonthUnlock> months;
}

class EasterEggHint {
  const EasterEggHint({
    required this.monthLabel,
    required this.message,
    required this.eggAlreadyFound,
  });

  final String monthLabel;
  final String message;
  final bool eggAlreadyFound;
}

class ChallengeEasterEggService {
  const ChallengeEasterEggService._();

  /// Shortest challenge that hides eggs, in days.
  static const int minDurationDays = 30;
  static const String metaTrophyTitle = 'Celestial Vault';

  /// Egg names by calendar month, January first.
  static const List<String> _monthEggNames = [
    'Frost Sigil',
    'Dawn Ember',
    'Verdant Spark',
    'Rainlight Rune',
    'Bloom Cipher',
    'Suncrest Shard',
    'Highsky Glyph',
    'Harvest Ember',
    'Equinox Seal',
    'Amber Circuit',
    'Nightglass Mark',
    'Aurora Core',
  ];

  static bool isEligible(Activity activity) {
    if (activity.type != ActivityType.challenge) return false;
    final (start, end) = _window(activity);
    return end.difference(start).inDays + 1 >= minDurationDays;
  }

  /// Hides one egg in every calendar month the challenge touches, on one of
  /// its target days. [completionDateKeys] are the fully completed days.
  static EasterEggProgress evaluate({
    required Activity activity,
    required Set<String> completionDateKeys,
  }) {
    if (!isEligible(activity)) {
      return const EasterEggProgress(
        eligible: false,
        targetCount: 0,
        unlockedCount: 0,
        unlockedTitles: [],
        metaTrophyUnlocked: false,
        months: [],
      );
    }

    final (start, end) = _window(activity);
    final monthCount =
        (end.year - start.year) * 12 + end.month - start.month + 1;

    final months = <EasterEggMonthUnlock>[];
    for (var i = 0; i < monthCount; i++) {
      final monthStart = DateTime.utc(start.year, start.month + i, 1);
      final monthEnd = DateTime.utc(monthStart.year, monthStart.month + 1, 0);

      final eggDate = _eggDate(
        activity: activity,
        monthStart: monthStart,
        from: _maxDate(monthStart, start),
        to: _minDate(monthEnd, end),
      );
      if (eggDate == null) continue;

      months.add(
        EasterEggMonthUnlock(
          monthIndex: i,
          monthStart: monthStart,
          eggDate: eggDate,
          title: '${PaceDateUtils.shortMonth(monthStart.month)} '
              '${_monthEggNames[monthStart.month - 1]}',
          unlocked:
              completionDateKeys.contains(PaceDateUtils.toDateKey(eggDate)),
        ),
      );
    }

    final unlockedTitles = months
        .where((m) => m.unlocked)
        .map((m) => m.title)
        .toList(growable: false);

    return EasterEggProgress(
      eligible: true,
      targetCount: months.length,
      unlockedCount: unlockedTitles.length,
      unlockedTitles: unlockedTitles,
      metaTrophyUnlocked:
          months.isNotEmpty && unlockedTitles.length == months.length,
      months: months,
    );
  }

  /// Title of the egg hidden on [dateKey], or null if there is none.
  static String? unlockedEggTitleForDate({
    required Activity activity,
    required String dateKey,
  }) {
    final progress =
        evaluate(activity: activity, completionDateKeys: {dateKey});
    return progress.unlockedTitles.isEmpty
        ? null
        : progress.unlockedTitles.first;
  }

  static EasterEggHint? monthlyHint({
    required Activity activity,
    required Set<String> completionDateKeys,
    DateTime? now,
  }) {
    if (!isEligible(activity)) return null;

    final progress = evaluate(
      activity: activity,
      completionDateKeys: completionDateKeys,
    );

    final today = PaceDateUtils.toDateOnly(now ?? DateTime.now());
    final start = PaceDateUtils.toDateOnly(activity.startDate ?? activity.createdAt);
    final monthDelta = (today.year - start.year) * 12 + (today.month - start.month);

    final activeMonth = progress.months.where((m) => m.monthIndex == monthDelta);
    if (activeMonth.isEmpty) return null;
    final month = activeMonth.first;

    if (month.unlocked) {
      return EasterEggHint(
        monthLabel: PaceDateUtils.shortMonth(month.monthStart.month),
        message: 'Egg secured for this month.',
        eggAlreadyFound: true,
      );
    }

    if (today.day < 20) return null;

    final phase = _monthPhase(month.eggDate.day);
    return EasterEggHint(
      monthLabel: PaceDateUtils.shortMonth(month.monthStart.month),
      message: 'Radar ping: this month\'s egg is in the $phase of the month.',
      eggAlreadyFound: false,
    );
  }

  static String _monthPhase(int day) {
    if (day <= 10) return 'early days';
    if (day <= 20) return 'middle days';
    return 'late days';
  }

  static (DateTime, DateTime) _window(Activity activity) {
    final start =
        PaceDateUtils.toDateOnly(activity.startDate ?? activity.createdAt);
    final end = PaceDateUtils.toDateOnly(
      activity.endDate ?? DateTime.utc(start.year, 12, 31),
    );
    return (start, end);
  }

  /// Picks a target day between [from] and [to], always the same one for a
  /// given activity, month and range. Null when the range has no target day.
  static DateTime? _eggDate({
    required Activity activity,
    required DateTime monthStart,
    required DateTime from,
    required DateTime to,
  }) {
    final days = PaceDateUtils.dateRange(from, to)
        .where((day) => activity.isTargetDay(day.weekday))
        .toList(growable: false);
    if (days.isEmpty) return null;
    final hash = _stableHash(
      '${activity.id}:${activity.createdAt.toUtc().millisecondsSinceEpoch}:${monthStart.year}:${monthStart.month}',
    );
    return days[hash % days.length];
  }

  static int _stableHash(String input) {
    var hash = 2166136261;
    for (final code in input.codeUnits) {
      hash ^= code;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash;
  }

  static DateTime _maxDate(DateTime a, DateTime b) => a.isAfter(b) ? a : b;
  static DateTime _minDate(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
}
