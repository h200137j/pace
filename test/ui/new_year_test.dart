import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pace/data/models/activity.dart';
import 'package:pace/data/models/completion.dart';
import 'package:pace/providers/activity_provider.dart';
import 'package:pace/providers/completion_provider.dart';
import 'package:pace/providers/gamification_provider.dart';
import 'package:pace/providers/today_provider.dart';
import 'package:pace/ui/screens/create/create_activity_sheet.dart';
import 'package:pace/ui/screens/home/home_screen.dart';
import 'package:pace/ui/widgets/year_switcher.dart';

class _FixedToday extends TodayNotifier {
  _FixedToday(this.date);
  final DateTime date;
  @override
  DateTime build() => date;
}

Activity _activity(int id, String name, {ActivityType? type}) => Activity()
  ..id = id
  ..name = name
  ..type = type ?? ActivityType.challenge
  ..colorValue = 0xFF00897B
  ..iconCodePoint = Icons.bolt.codePoint
  ..targetDaysMask = 127
  ..startDate = DateTime(2026, 4, 13)
  ..endDate = type == ActivityType.task ? null : DateTime(2026, 12, 31)
  ..createdAt = DateTime(2026, 4, 13);

Future<void> _pumpHome(
    WidgetTester tester, DateTime today, List<Activity> activities) async {
  tester.view.physicalSize = const Size(1080, 3200);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      todayProvider.overrideWith(() => _FixedToday(today)),
      activitiesProvider.overrideWith((_) => Stream.value(activities)),
      gamificationProfileProvider.overrideWith((_) => Stream.value(null)),
      activityByIdProvider.overrideWith((_, id) =>
          Stream.value(activities.firstWhere((a) => a.id == id))),
      completionsForActivityProvider.overrideWith((_, id) => Stream.value([
            Completion()
              ..activityId = id
              ..dateKey = '2026-12-31'
              ..completedAt = DateTime(2026, 12, 31),
          ])),
    ],
    child: const MaterialApp(home: HomeScreen()),
  ));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('Dec 31 shows the challenge as active on its last day',
      (tester) async {
    await _pumpHome(tester, DateTime.utc(2026, 12, 31), [_activity(1, 'Read 2026')]);
    expect(find.text('Last day'), findsOneWidget);
    expect(find.text('Finished'), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('Jan 1 moves it to Finished and offers the 2027 version',
      (tester) async {
    await _pumpHome(tester, DateTime.utc(2027, 1, 1), [
      _activity(1, 'Read 2026'),
      _activity(2, 'Water', type: ActivityType.task),
    ]);
    // Section header and card label.
    expect(find.text('Finished'), findsNWidgets(2));
    // Only the active task has a check-in button.
    expect(find.byIcon(Icons.add_rounded), findsNWidgets(2)); // task + FAB

    await tester.tap(find.text('Start 2027 version'));
    await tester.pumpAndSettle();
    final sheet =
        tester.widget<CreateActivitySheet>(find.byType(CreateActivitySheet));
    expect(sheet.template?.name, 'Read 2026');
    expect(find.text('Read 2027'), findsOneWidget);
  });

  testWidgets('restart button goes away once the 2027 version exists',
      (tester) async {
    await _pumpHome(tester, DateTime.utc(2027, 1, 1), [
      _activity(1, 'Read 2026'),
      _activity(2, 'Read 2027')..endDate = DateTime(2027, 12, 31),
    ]);
    expect(find.text('Start 2027 version'), findsNothing);
  });

  testWidgets('year switcher steps within the available years', (tester) async {
    var year = 2027;
    await tester.pumpWidget(MaterialApp(
      home: Material(
        child: StatefulBuilder(
          builder: (_, setState) => YearSwitcher(
            years: const [2026, 2027],
            selected: year,
            onChanged: (y) => setState(() => year = y),
          ),
        ),
      ),
    ));
    await tester.tap(find.byTooltip('Next year'));
    expect(year, 2027);
    await tester.tap(find.byTooltip('Previous year'));
    await tester.pump();
    expect(find.text('2026'), findsOneWidget);
  });
}
