import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/date_utils.dart';

/// The current date. Updates at midnight and when the app returns to the
/// foreground, so screens left open overnight do not keep showing yesterday.
final todayProvider =
    NotifierProvider<TodayNotifier, DateTime>(TodayNotifier.new);

class TodayNotifier extends Notifier<DateTime> {
  Timer? _midnight;

  @override
  DateTime build() {
    final lifecycle = AppLifecycleListener(onResume: _refresh);
    ref.onDispose(() {
      lifecycle.dispose();
      _midnight?.cancel();
    });
    _scheduleMidnight();
    return PaceDateUtils.toDateOnly(DateTime.now());
  }

  void _refresh() {
    state = PaceDateUtils.toDateOnly(DateTime.now());
    _scheduleMidnight();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day + 1, 0, 0, 1);
    _midnight = Timer(next.difference(now), _refresh);
  }
}
