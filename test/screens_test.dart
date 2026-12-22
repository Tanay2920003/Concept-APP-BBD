import 'package:bbdu_one/data/app_preferences.dart';
import 'package:bbdu_one/data/student_store.dart';
import 'package:bbdu_one/main.dart';
import 'package:bbdu_one/screens/demo_student_center.dart';
import 'package:bbdu_one/ui/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Layout overflows fail these tests, so they cover small and large-text use.
void main() {
  void phone(WidgetTester tester, Size size, double textScale) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  for (final (name, size, scale) in [
    ('regular phone', const Size(411, 914), 1.0),
    ('small phone, large text', const Size(360, 640), 1.3),
  ]) {
    for (final theme in [AppThemePreference.light, AppThemePreference.dark]) {
      testWidgets('all tabs lay out: $name, ${theme.name}', (tester) async {
        phone(tester, size, scale);
        await tester.pumpWidget(
          BbduOneApp(
            preferences: AppPreferences(
              seenWelcome: true,
              autoRefreshNotices: false,
              themePreference: theme,
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        for (final tab in ['Campus', 'To-do', 'Student', 'Home']) {
          await tester.tap(find.byTooltip(tab));
          await tester.pumpAndSettle();
          final list = find.byType(Scrollable).hitTestable().first;
          for (var i = 0; i < 4; i++) {
            await tester.drag(list, const Offset(0, -500), warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 300));
          }
          await tester.pumpAndSettle();
        }
      });
    }

    testWidgets('all records lay out: $name', (tester) async {
      phone(tester, size, scale);
      for (var section = 0; section < 6; section++) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(section),
            theme: buildAppTheme(Brightness.light, AppAccent.coral),
            home: DemoStudentCenterScreen(
              store: StudentStore(),
              initialSection: section,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(
          find.byType(TabBarView),
          const Offset(0, -900),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('welcome leads to Home', (tester) async {
    phone(tester, const Size(360, 640), 1.0);
    await tester.pumpWidget(
      const BbduOneApp(preferences: AppPreferences(autoRefreshNotices: false)),
    );
    await tester.tap(find.text('Let’s go'));
    await tester.pumpAndSettle();
    expect(find.text('Attendance'), findsOneWidget);
  });

  testWidgets('marking a class can be undone', (tester) async {
    phone(tester, const Size(411, 914), 1.0);
    final store = StudentStore();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light, AppAccent.coral),
        home: DemoStudentCenterScreen(store: store, initialSection: 3),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Attended').first);
    await tester.pumpAndSettle();
    expect(store.attendance['Database Systems'], [21, 29]);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.attendance['Database Systems'], [20, 28]);
  });

  testWidgets('a task needs a title', (tester) async {
    phone(tester, const Size(411, 914), 1.0);
    final store = StudentStore();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light, AppAccent.coral),
        home: DemoStudentCenterScreen(store: store, initialSection: 5),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Add task').last);
    await tester.pumpAndSettle();
    expect(find.text('Enter what you need to do'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Buy graph paper');
    await tester.tap(find.widgetWithText(FilledButton, 'Add task').last);
    await tester.pumpAndSettle();
    expect(store.tasks.any((t) => t.title == 'Buy graph paper'), isTrue);
  });

  for (final (name, size, scale, theme) in [
    ('regular', const Size(411, 914), 1.0, AppThemePreference.light),
    (
      'small phone, large text, dark',
      const Size(360, 640),
      1.3,
      AppThemePreference.dark,
    ),
  ]) {
    testWidgets('More opens library, courses and settings: $name', (
      tester,
    ) async {
      phone(tester, size, scale);
      await tester.pumpWidget(
        BbduOneApp(
          preferences: AppPreferences(
            seenWelcome: true,
            autoRefreshNotices: false,
            themePreference: theme,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      for (final (item, content) in [
        ('Courses', 'Programs from BBDU’s public course catalogue.'),
        ('Settings', 'Appearance'),
        ('Campus library', 'Your borrowed books'),
      ]) {
        await tester.tap(find.byTooltip('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(item));
        await tester.pumpAndSettle();
        expect(find.text(content), findsOneWidget);
        for (var i = 0; i < 4; i++) {
          await tester.drag(
            find.byType(Scrollable).hitTestable().first,
            const Offset(0, -500),
            warnIfMissed: false,
          );
          await tester.pump(const Duration(milliseconds: 300));
        }
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('a library return lands on the to-do tab', (tester) async {
    phone(tester, const Size(411, 1400), 1.0);
    await tester.pumpWidget(
      const BbduOneApp(
        preferences: AppPreferences(
          seenWelcome: true,
          autoRefreshNotices: false,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Campus library'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add return to to-do').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('On your to-do list'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('To-do'));
    await tester.pumpAndSettle();
    expect(find.text('Return Database System Concepts'), findsOneWidget);
  });
}
