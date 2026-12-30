import 'package:flutter_test/flutter_test.dart';
import 'package:pace/core/utils/challenge_window.dart';
import 'package:pace/core/utils/streak_calculator.dart';
import 'package:pace/data/models/activity.dart';

Activity _challenge({String name = 'Read 2026', DateTime? end}) => Activity()
  ..name = name
  ..type = ActivityType.challenge
  ..endDate = end ?? DateTime(2026, 12, 31, 2);

void main() {
  test('last day still counts, next day is finished', () {
    final a = _challenge();
    expect(a.isFinished(DateTime(2026, 12, 31, 23, 59)), isFalse);
    expect(a.isFinished(DateTime(2027, 1, 1)), isTrue);
    expect(a.acceptsCheckInOn('2026-12-31'), isTrue);
    expect(a.acceptsCheckInOn('2027-01-01'), isFalse);
  });

  test('tasks never finish', () {
    final a = Activity()
      ..name = 'Water'
      ..type = ActivityType.task;
    expect(a.isFinished(DateTime(2030)), isFalse);
    expect(a.acceptsCheckInOn('2030-01-01'), isTrue);
  });

  test('follow-up name swaps only the end year', () {
    expect(_challenge().nameForYear(2027), 'Read 2027');
    expect(_challenge(name: '2026 pages in 2026').nameForYear(2027),
        '2026 pages in 2027');
    expect(_challenge(name: 'Read').nameForYear(2027), 'Read');
  });

  test('default end moves to next year in the last week of December', () {
    expect(defaultChallengeEnd(DateTime(2027, 1, 1)), DateTime.utc(2027, 12, 31));
    expect(defaultChallengeEnd(DateTime(2026, 12, 25)), DateTime.utc(2026, 12, 31));
    expect(defaultChallengeEnd(DateTime(2026, 12, 26)), DateTime.utc(2027, 12, 31));
  });

  test('year list spans the first record to now', () {
    expect(yearsWithData(['2026-04-13', '2027-01-01'], DateTime(2028, 2)),
        [2026, 2027, 2028]);
    expect(yearsWithData([], DateTime(2027)), [2027]);
  });

  test('streak runs across new year', () {
    final s = StreakCalculator.calculate(
      {'2026-12-30', '2026-12-31', '2027-01-01'},
      today: DateTime(2027, 1, 1),
    );
    expect(s.current, 3);
    expect(s.longest, 3);
  });
}
