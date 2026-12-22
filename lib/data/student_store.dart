import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../services/platform_bridge.dart';
import 'demo_student.dart';

class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    required this.course,
    required this.dueDate,
    this.isDone = false,
  });

  factory StudyTask.fromJson(Map<String, dynamic> json) => StudyTask(
    id: json['id'] as String,
    title: json['title'] as String,
    course: json['course'] as String,
    dueDate: DateTime.parse(json['dueDate'] as String),
    isDone: json['isDone'] as bool? ?? false,
  );

  final String id;
  final String title;
  final String course;
  final DateTime dueDate;
  final bool isDone;

  StudyTask copyWith({bool? isDone}) => StudyTask(
    id: id,
    title: title,
    course: course,
    dueDate: dueDate,
    isDone: isDone ?? this.isDone,
  );

  Map<String, Object> toJson() => <String, Object>{
    'id': id,
    'title': title,
    'course': course,
    'dueDate': dueDate.toIso8601String(),
    'isDone': isDone,
  };
}

/// Sample tasks shown on first launch, dated relative to today so the demo
/// never looks stale.
List<StudyTask> demoTasks(DateTime now) {
  DateTime inDays(int days) => DateTime(now.year, now.month, now.day + days);
  return <StudyTask>[
    StudyTask(
      id: 'demo-1',
      title: 'Submit normalisation worksheet',
      course: 'Database Systems',
      dueDate: inDays(1),
    ),
    StudyTask(
      id: 'demo-2',
      title: 'Finish AVL tree lab record',
      course: 'Data Structures',
      dueDate: inDays(3),
    ),
    StudyTask(
      id: 'demo-3',
      title: 'Revise subnetting problems',
      course: 'Computer Networks',
      dueDate: inDays(6),
    ),
    StudyTask(
      id: 'demo-4',
      title: 'Prepare a two-minute talk',
      course: 'Professional Communication',
      dueDate: inDays(12),
    ),
    StudyTask(
      id: 'demo-5',
      title: 'Read the chapter on relations',
      course: 'Discrete Mathematics',
      dueDate: inDays(0),
      isDone: true,
    ),
  ];
}

/// Attendance and planner state shared by Home, the Student tab and records.
/// Everything here is stored only on the device.
class StudentStore extends ChangeNotifier {
  StudentStore({DateTime? now}) : _tasks = demoTasks(now ?? DateTime.now());

  Map<String, List<int>> _attendance = copyDemoAttendance(
    demoAttendanceDefaults,
  );
  List<StudyTask> _tasks;

  Map<String, List<int>> get attendance => _attendance;

  /// Open tasks first, each group ordered by due date.
  List<StudyTask> get tasks => _tasks.toList()
    ..sort((a, b) {
      if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
      return a.dueDate.compareTo(b.dueDate);
    });

  List<StudyTask> get openTasks => tasks.where((task) => !task.isDone).toList();

  Future<void> load() async {
    final storedAttendance = await PlatformBridge.loadAttendance();
    final storedTasks = await PlatformBridge.loadStudyTasks();
    _attendance = _decodeAttendance(storedAttendance) ?? _attendance;
    _tasks = _decodeTasks(storedTasks) ?? _tasks;
    notifyListeners();
  }

  static Map<String, List<int>>? _decodeAttendance(String? encoded) {
    if (encoded == null) return null;
    try {
      final decoded = jsonDecode(encoded) as Map<String, dynamic>;
      // Start from the current course list so records saved by an earlier
      // version with other courses cannot leave gaps.
      final records = copyDemoAttendance(demoAttendanceDefaults);
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (records.containsKey(entry.key) &&
            value is List &&
            value.length >= 2 &&
            value[0] is num &&
            value[1] is num) {
          records[entry.key] = <int>[
            (value[0] as num).toInt(),
            (value[1] as num).toInt(),
          ];
        }
      }
      return records;
    } catch (_) {
      return null;
    }
  }

  static List<StudyTask>? _decodeTasks(String? encoded) {
    if (encoded == null) return null;
    try {
      return (jsonDecode(encoded) as List<dynamic>)
          .map(
            (value) =>
                StudyTask.fromJson(Map<String, dynamic>.from(value as Map)),
          )
          .toList();
    } catch (_) {
      return null;
    }
  }

  void recordClass(String course, {required bool present}) {
    final record = _attendance[course] ?? <int>[0, 0];
    setAttendance(course, <int>[record[0] + (present ? 1 : 0), record[1] + 1]);
  }

  void setAttendance(String course, List<int> record) {
    _attendance = copyDemoAttendance(_attendance)..[course] = record;
    _saveAttendance();
  }

  void addTask(StudyTask task) {
    _tasks = [..._tasks, task];
    _saveTasks();
  }

  void toggleTask(StudyTask task) {
    _tasks = [
      for (final item in _tasks)
        item.id == task.id ? item.copyWith(isDone: !item.isDone) : item,
    ];
    _saveTasks();
  }

  void removeTask(StudyTask task) {
    _tasks = _tasks.where((item) => item.id != task.id).toList();
    _saveTasks();
  }

  void resetToSample() {
    _attendance = copyDemoAttendance(demoAttendanceDefaults);
    _tasks = demoTasks(DateTime.now());
    _saveAttendance();
    _saveTasks();
  }

  void _saveAttendance() {
    notifyListeners();
    PlatformBridge.saveAttendance(jsonEncode(_attendance));
  }

  void _saveTasks() {
    notifyListeners();
    PlatformBridge.saveStudyTasks(
      jsonEncode(_tasks.map((task) => task.toJson()).toList()),
    );
  }
}
