import 'package:bbdu_one/data/app_preferences.dart';
import 'package:bbdu_one/data/demo_student.dart';
import 'package:bbdu_one/data/student_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('attendance advice is the exact boundary for every record', () {
    bool onTarget(int attended, int held) => attended * 4 >= held * 3;
    for (var held = 1; held <= 60; held++) {
      for (var attended = 0; attended <= held; attended++) {
        final miss = classesCanMiss(attended, held);
        final need = classesNeeded(attended, held);
        if (onTarget(attended, held)) {
          expect(need, 0);
          expect(onTarget(attended, held + miss), isTrue);
          expect(onTarget(attended, held + miss + 1), isFalse);
        } else {
          expect(miss, 0);
          expect(onTarget(attended + need, held + need), isTrue);
          expect(onTarget(attended + need - 1, held + need - 1), isFalse);
        }
      }
    }
  });

  group('currentOrNextClass', () {
    // 23 December 2026 is a Wednesday.
    test('before, during and between classes', () {
      final early = currentOrNextClass(DateTime(2026, 12, 23, 8))!;
      expect(early.details.title, 'Data Structures');
      expect(early.start, DateTime(2026, 12, 23, 10));

      final during = DateTime(2026, 12, 23, 10, 30);
      expect(currentOrNextClass(during)!.isOngoing(during), isTrue);
      expect(currentOrNextClass(during)!.progress(during), closeTo(.5, .001));

      final between = currentOrNextClass(DateTime(2026, 12, 23, 11))!;
      expect(between.details.title, 'Operating Systems');
    });

    test('skips the weekend', () {
      final next = currentOrNextClass(DateTime(2026, 12, 25, 18))!;
      expect(next.start, DateTime(2026, 12, 28, 9));
    });
  });

  test('grades: CGPA is credit weighted and projection is consistent', () {
    expect(demoSemesters.last.sgpa, closeTo(118.4 / 14, 1e-9));
    expect(projectedCgpa(demoCgpa), closeTo(demoCgpa, 1e-9));
    expect(projectedCgpa(10), greaterThan(demoCgpa));
  });

  test('fee and receipt samples add up', () {
    expect(
      demoReceipts.fold(0, (sum, item) => sum + item.amount),
      demoStudent.feesPaid,
    );
    expect(formatRupees(165000), '₹1,65,000');
  });

  test('every timetable class belongs to a tracked course', () {
    for (final day in demoWeeklySchedule.values) {
      for (final item in day) {
        final course = item.title.replaceFirst(RegExp(r' Lab$'), '');
        expect(demoAttendanceDefaults, contains(course));
      }
    }
  });

  test('preferences survive a round trip and bad data', () {
    const saved = AppPreferences(
      themePreference: AppThemePreference.dark,
      accent: AppAccent.mint,
      compactCards: true,
      defaultTab: 2,
      seenWelcome: true,
    );
    final restored = AppPreferences.decode(saved.encode());
    expect(restored.encode(), saved.encode());
    expect(AppPreferences.decode('not json').seenWelcome, isFalse);
    expect(
      AppPreferences.decode('{"accent":"citron"}').accent,
      AppAccent.coral,
    );
  });

  test('store records attendance and moves finished tasks last', () {
    final store = StudentStore();
    store.recordClass('Data Structures', present: true);
    expect(store.attendance['Data Structures'], [28, 31]);
    final first = store.tasks.first;
    store.toggleTask(first);
    expect(store.openTasks, isNot(contains(first)));
    expect(store.tasks.last.isDone, isTrue);
  });
}
