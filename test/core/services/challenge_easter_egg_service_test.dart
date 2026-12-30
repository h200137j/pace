import 'package:flutter_test/flutter_test.dart';
import 'package:pace/core/services/challenge_easter_egg_service.dart';
import 'package:pace/core/utils/date_utils.dart';
import 'package:pace/data/models/activity.dart';

Activity _challenge(
  DateTime start,
  DateTime end, {
  ActivityDifficulty difficulty = ActivityDifficulty.medium,
  int targetDaysMask = 127,
}) =>
    Activity()
      ..id = 1
      ..name = 'Read'
      ..type = ActivityType.challenge
      ..difficulty = difficulty
      ..targetDaysMask = targetDaysMask
      ..createdAt = start
      ..startDate = start
      ..endDate = end;

Set<String> _eggDays(Activity a) => ChallengeEasterEggService.evaluate(
      activity: a,
      completionDateKeys: const {},
    ).months.map((m) => PaceDateUtils.toDateKey(m.eggDate)).toSet();

void main() {
  test('every difficulty qualifies from 30 days', () {
    final start = DateTime(2027, 3, 1);
    for (final difficulty in ActivityDifficulty.values) {
      expect(
        ChallengeEasterEggService.isEligible(
          _challenge(start, DateTime(2027, 3, 30), difficulty: difficulty),
        ),
        isTrue,
      );
    }
    expect(
      ChallengeEasterEggService.isEligible(
        _challenge(start, DateTime(2027, 3, 29)),
      ),
      isFalse,
    );
    expect(
      ChallengeEasterEggService.isEligible(
        _challenge(start, DateTime(2027, 12, 31))..type = ActivityType.task,
      ),
      isFalse,
    );
  });

  test('part-year challenge has one egg per month and can win the trophy', () {
    final a = _challenge(DateTime(2026, 4, 13), DateTime(2026, 12, 31));
    final days = _eggDays(a);
    expect(days, hasLength(9));

    final all = ChallengeEasterEggService.evaluate(
      activity: a,
      completionDateKeys: days,
    );
    expect(all.targetCount, 9);
    expect(all.metaTrophyUnlocked, isTrue);
    expect(all.unlockedTitles.first, 'Apr Rainlight Rune');

    final missingOne = ChallengeEasterEggService.evaluate(
      activity: a,
      completionDateKeys: days.skip(1).toSet(),
    );
    expect(missingOne.unlockedCount, 8);
    expect(missingOne.metaTrophyUnlocked, isFalse);
  });

  test('challenge started on Dec 31 covers all of the next year', () {
    final a = _challenge(DateTime(2026, 12, 31), DateTime(2027, 12, 31));
    expect(_eggDays(a), hasLength(13));
  });

  test('eggs only hide on target days inside the challenge', () {
    const weekdays = 31;
    final a = _challenge(
      DateTime(2027, 1, 20),
      DateTime(2027, 6, 5),
      targetDaysMask: weekdays,
    );
    for (final key in _eggDays(a)) {
      final day = PaceDateUtils.fromDateKey(key);
      expect(day.weekday, lessThanOrEqualTo(DateTime.friday));
      expect(day.isBefore(DateTime.utc(2027, 1, 20)), isFalse);
      expect(day.isAfter(DateTime.utc(2027, 6, 5)), isFalse);
    }
  });

  test('popup fires on exactly the days the gallery counts', () {
    final a = _challenge(DateTime(2027, 1, 1), DateTime(2027, 12, 31));
    final popupDays = {
      for (final day
          in PaceDateUtils.dateRange(DateTime(2027), DateTime(2027, 12, 31)))
        if (ChallengeEasterEggService.unlockedEggTitleForDate(
              activity: a,
              dateKey: PaceDateUtils.toDateKey(day),
            ) !=
            null)
          PaceDateUtils.toDateKey(day),
    };
    expect(popupDays, _eggDays(a));
    expect(popupDays, hasLength(12));
  });
}
