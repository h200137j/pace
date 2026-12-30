import '../../data/models/activity.dart';
import 'date_utils.dart';

/// Date rules for challenges, which run from their start date through their
/// end date. The end date itself still counts.
extension ChallengeWindow on Activity {
  /// Last day that counts, or null for activities that never end.
  DateTime? get lastDay {
    final end = endDate;
    if (type != ActivityType.challenge || end == null) return null;
    return PaceDateUtils.toDateOnly(end);
  }

  /// Whether the last day is over.
  bool isFinished([DateTime? now]) => isFinishedBefore(now ?? DateTime.now());

  /// Whether the last day falls before [date].
  bool isFinishedBefore(DateTime date) {
    final last = lastDay;
    return last != null && PaceDateUtils.toDateOnly(date).isAfter(last);
  }

  /// Whether a check-in may be logged for [dateKey]. Days up to the end date
  /// can still be filled in after the challenge finishes.
  bool acceptsCheckInOn(String dateKey) =>
      !isFinishedBefore(PaceDateUtils.fromDateKey(dateKey));

  /// Name for a follow-up challenge in [year]: "Read 2026" becomes "Read 2027".
  String nameForYear(int year) {
    final last = lastDay;
    if (last == null) return name;
    final oldYear = '${last.year}';
    final index = name.lastIndexOf(oldYear);
    if (index < 0) return name;
    return name.replaceRange(index, index + oldYear.length, '$year');
  }
}

/// Default end date for a new challenge: the end of this year, or of next year
/// when less than a week is left, since a challenge lasts at least 7 days.
DateTime defaultChallengeEnd(DateTime now) {
  final today = PaceDateUtils.toDateOnly(now);
  final yearEnd = DateTime.utc(today.year, 12, 31);
  return yearEnd.difference(today).inDays < 6
      ? DateTime.utc(today.year + 1, 12, 31)
      : yearEnd;
}

/// Years to offer in a year switcher, oldest first. Always includes [now]'s.
List<int> yearsWithData(Iterable<String> dateKeys, DateTime now) {
  var first = now.year;
  for (final key in dateKeys) {
    final year = int.parse(key.substring(0, 4));
    if (year < first) first = year;
  }
  return [for (var year = first; year <= now.year; year++) year];
}
