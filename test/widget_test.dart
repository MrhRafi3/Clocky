import 'package:clocky/main.dart';
import 'package:clocky/views/alarm/alarm_dialog.dart';
import 'package:clocky/views/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_10y.dart' as tz;

void main() {
  setUpAll(() {
    tz.initializeTimeZones();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SplashScreen mounts and disposes cleanly with no pending timers', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('MRH RAFI'), findsOneWidget);

    // Replace widget tree before splash completes; no pending Timer assertion should fail.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('HomeScreen navigates across Clock, Alarm, and Stopwatch tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('WORLD CLOCK'), findsOneWidget);

    await tester.tap(find.byTooltip('Alarm'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('ALARM'), findsOneWidget);

    await tester.tap(find.byTooltip('Stopwatch'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('STOPWATCH'), findsOneWidget);
  });

  testWidgets('AlarmDialog fits narrow 320px screen without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AlarmDialog(onSave: (_) {})),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ADD ALARM'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
