import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_preferences.dart';
import '../data/demo_student.dart';
import '../data/student_store.dart';
import '../services/platform_bridge.dart';
import '../ui/entry_cards.dart';
import '../ui/app_ui.dart';
import 'student_screen.dart';

const _pagePadding = EdgeInsets.fromLTRB(18, 18, 18, 32);

/// All student records behind one scrollable tab bar.
///
/// [initialSection]: 0 ID card, 1 timetable, 2 fees, 3 attendance, 4 results,
/// 5 to-do.
class DemoStudentCenterScreen extends StatelessWidget {
  const DemoStudentCenterScreen({
    super.key,
    required this.store,
    this.initialSection = 0,
    this.showSample = true,
  });

  final StudentStore store;
  final int initialSection;
  final bool showSample;

  // Tab order follows how often a student needs each record.
  static const _tabs = <(int, String)>[
    (1, 'Timetable'),
    (3, 'Attendance'),
    (5, 'To-do'),
    (4, 'Results'),
    (2, 'Fees'),
    (0, 'ID card'),
  ];

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: _tabs.length,
    initialIndex: _tabs
        .indexWhere((tab) => tab.$1 == initialSection)
        .clamp(0, _tabs.length - 1),
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Student records'),
        actions: [
          if (showSample)
            Padding(
              padding: const EdgeInsets.only(right: 18),
              child: Text(
                'Sample data',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
        bottom: TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          tabs: [for (final tab in _tabs) Tab(text: tab.$2)],
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => TabBarView(
            children: [
              const _TimetablePage(),
              _AttendancePage(store: store),
              TodoPage(store: store),
              const _ResultsPage(),
              const _FeesPage(),
              _ProfilePage(showSample: showSample),
            ],
          ),
        ),
      ),
    ),
  );
}

class _TimetablePage extends StatefulWidget {
  const _TimetablePage();

  @override
  State<_TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<_TimetablePage>
    with AutomaticKeepAliveClientMixin {
  late DateTime _day;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    // Opens on the day of the class Home is showing.
    final now = DateTime.now();
    final target = currentOrNextClass(now)?.start ?? now;
    _day = DateTime(target.year, target.month, target.day);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final monday = DateTime(_day.year, _day.month, _day.day - _day.weekday + 1);
    final classes = classesOn(_day);
    return ListView(
      padding: _pagePadding,
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: _DayButton(
                  date: DateTime(monday.year, monday.month, monday.day + i),
                  selected: _day.weekday == i + 1,
                  isToday:
                      daysBetween(
                        now,
                        DateTime(monday.year, monday.month, monday.day + i),
                      ) ==
                      0,
                  onTap: () => setState(
                    () => _day = DateTime(
                      monday.year,
                      monday.month,
                      monday.day + i,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 22),
        if (classes.isEmpty)
          const EmptyState(
            title: 'No classes',
            body: 'A free day. Your to-do list has what’s due next.',
          )
        else
          for (final (index, item) in classes.indexed)
            _ClassRow(
              item: item,
              now: now,
              isLast: index == classes.length - 1,
            ),
        const SizedBox(height: 14),
        const SectionTitle('Academic dates'),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            children: [
              for (final item in demoAcademicDates)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(item.title, style: text.titleMedium),
                      ),
                      Text(
                        fullDate(item.date),
                        style: text.bodyMedium!.copyWith(
                          color: daysBetween(now, item.date) < 0
                              ? p.muted
                              : p.ink,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.date,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final color = selected ? Colors.white : p.ink;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? p.hero : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                Text(
                  demoWeekdayFor(date),
                  style: TextStyle(
                    color: selected ? Colors.white : p.muted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${date.day}',
                  style: TextStyle(
                    color: color,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isToday
                        ? (selected ? p.accent : p.alert)
                        : Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ClassRow extends StatelessWidget {
  const _ClassRow({
    required this.item,
    required this.now,
    required this.isLast,
  });

  final ScheduledClass item;
  final DateTime now;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final ongoing = item.isOngoing(now);
    final finished = !item.end.isAfter(now);
    final times = item.details.time.split('–');
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 54,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 14),
                Text(times.first, style: text.titleMedium),
                Text(times.last, style: text.bodySmall),
              ],
            ),
          ),
          SizedBox(
            width: 26,
            child: Column(
              children: [
                const SizedBox(height: 18),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ongoing
                        ? p.accent
                        : finished
                        ? p.muted
                        : subjectColor(item.details.title),
                    border: ongoing ? Border.all(color: p.ink, width: 2) : null,
                  ),
                ),
                if (!isLast)
                  Expanded(child: Container(width: 2, color: p.line)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                color: ongoing ? p.peach : null,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (ongoing)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          'Happening now',
                          style: text.bodySmall!.copyWith(
                            color: p.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    Text(
                      item.details.title,
                      style: text.titleMedium!.copyWith(
                        color: finished ? p.muted : p.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.details.kind} in ${item.details.room}',
                      style: text.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendancePage extends StatelessWidget {
  const _AttendancePage({required this.store});
  final StudentStore store;

  void _record(BuildContext context, String course, bool present) {
    final before = store.attendance[course]!;
    HapticFeedback.selectionClick();
    store.recordClass(course, present: present);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            present
                ? 'Nice! $course marked attended'
                : '$course marked missed. You’ll get the next one.',
          ),
          persist: false,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => store.setAttendance(course, before),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final overall = attendancePercentage(store.attendance);
    // Subjects that need action come first.
    final courses = store.attendance.entries.toList()
      ..sort(
        (a, b) => (a.value[0] / a.value[1]).compareTo(b.value[0] / b.value[1]),
      );
    return ListView(
      key: const PageStorageKey('attendance'),
      padding: _pagePadding,
      children: [
        Row(
          children: [
            MoodFace(
              mood:
                  courses.every(
                    (c) => classesNeeded(c.value[0], c.value[1]) == 0,
                  )
                  ? 1
                  : -.2,
              size: 60,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text('$overall% overall', style: text.headlineLarge),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Mark each class as it happens. The line on each bar is the '
          '$attendanceTarget% target.',
          style: text.bodyMedium,
        ),
        const SizedBox(height: 18),
        for (final course in courses)
          Padding(
            key: ValueKey(course.key),
            padding: const EdgeInsets.only(bottom: 12),
            child: _CourseAttendance(
              course: course.key,
              attended: course.value[0],
              held: course.value[1],
              onRecord: (present) => _record(context, course.key, present),
            ),
          ),
      ],
    );
  }
}

class _CourseAttendance extends StatelessWidget {
  const _CourseAttendance({
    required this.course,
    required this.attended,
    required this.held,
    required this.onRecord,
  });

  final String course;
  final int attended;
  final int held;
  final ValueChanged<bool> onRecord;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final percent = held == 0 ? 0.0 : attended * 100 / held;
    final need = classesNeeded(attended, held);
    final spare = classesCanMiss(attended, held);
    String count(int n) => '$n ${n == 1 ? 'class' : 'classes'}';
    final advice = need > 0
        ? 'Make the next ${count(need)} and you’re back at $attendanceTarget%'
        : spare > 0
        ? 'Looking good! You can miss ${count(spare)} and stay on target'
        : 'On target, with no class to spare';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: subjectColor(course),
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(child: Text(course, style: text.titleMedium)),
              Text('${percent.round()}%', style: text.titleLarge),
            ],
          ),
          const SizedBox(height: 8),
          AttendanceBar(percent: percent),
          const SizedBox(height: 8),
          Text(
            advice,
            style: text.bodyMedium!.copyWith(
              color: need > 0 ? p.alert : p.ink,
              fontWeight: need > 0 ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          const SizedBox(height: 2),
          Text('$attended of $held attended', style: text.bodySmall),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => onRecord(false),
                  child: const Text('Missed'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => onRecord(true),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  child: const Text('Attended'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The to-do list, shared by the bottom bar and the student records.
class TodoPage extends StatelessWidget {
  const TodoPage({super.key, required this.store, this.asTab = false});

  /// True in the bottom bar, where it needs its own title and clears the bar.
  final bool asTab;
  final StudentStore store;

  Future<void> _add(BuildContext context) async {
    final task = await showModalBottomSheet<StudyTask>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _AddTaskSheet(),
    );
    if (task != null) store.addTask(task);
  }

  void _remove(BuildContext context, StudyTask task) {
    store.removeTask(task);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted: ${task.title}'),
          persist: false,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => store.addTask(task),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final tasks = store.tasks;
    int days(StudyTask t) => daysBetween(now, t.dueDate);
    final groups = <(String, List<StudyTask>)>[
      ('Overdue', tasks.where((t) => !t.isDone && days(t) < 0).toList()),
      (
        'Next 7 days',
        tasks.where((t) => !t.isDone && days(t) >= 0 && days(t) < 7).toList(),
      ),
      ('Later', tasks.where((t) => !t.isDone && days(t) >= 7).toList()),
      ('Done', tasks.where((t) => t.isDone).toList()),
    ];
    final p = AppPalette.of(context);
    final done = tasks.where((task) => task.isDone).length;
    final left = tasks.length - done;
    return Column(
      children: [
        if (asTab)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
            child: AppCard(
              color: p.tints[1],
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('To-do', style: text.headlineLarge),
                        const SizedBox(height: 4),
                        Text(
                          left == 0
                              ? 'All clear. Go enjoy your day!'
                              : done == 0
                              ? '$left to go. Start with the quick one.'
                              : '$done done, $left to go. Keep it up!',
                          style: text.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  MoodFace(mood: left == 0 ? 1 : .6, size: 60),
                ],
              ),
            ),
          ),
        Expanded(
          child: tasks.isEmpty
              ? const EmptyState(
                  title: 'Nothing on your plate',
                  body: 'Add an assignment or revision session and we’ll keep track of it.',
                )
              : ListView(
                  key: const PageStorageKey('todo'),
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                  children: [
                    for (final (title, items) in groups)
                      if (items.isNotEmpty) ...[
                        SectionTitle(title),
                        for (final task in items)
                          Padding(
                            key: ValueKey(task.id),
                            padding: const EdgeInsets.only(bottom: 9),
                            child: _TaskTile(
                              task: task,
                              now: now,
                              onToggle: () {
                                HapticFeedback.selectionClick();
                                store.toggleTask(task);
                              },
                              onDelete: () => _remove(context, task),
                            ),
                          ),
                      ],
                    const SizedBox(height: 6),
                    Text(
                      'Tasks are saved on this device only.',
                      textAlign: TextAlign.center,
                      style: text.bodySmall,
                    ),
                  ],
                ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            8,
            18,
            asTab ? 128 + MediaQuery.viewPaddingOf(context).bottom : 14,
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _add(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add task'),
            ),
          ),
        ),
      ],
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    required this.task,
    required this.now,
    required this.onToggle,
    required this.onDelete,
  });

  final StudyTask task;
  final DateTime now;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final urgent = !task.isDone && daysBetween(now, task.dueDate) <= 1;
    return AppCard(
      onTap: onToggle,
      padding: const EdgeInsets.fromLTRB(4, 8, 2, 8),
      child: Row(
        children: [
          Checkbox(
            value: task.isDone,
            onChanged: (_) => onToggle(),
            activeColor: p.good,
            checkColor: p.card,
            side: BorderSide(color: p.muted, width: 1.6),
            semanticLabel: task.title,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: text.titleMedium!.copyWith(
                    color: task.isDone ? p.muted : p.ink,
                    decoration: task.isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(task.course, style: text.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            relativeDay(task.dueDate, now),
            style: text.bodySmall!.copyWith(
              color: urgent ? p.alert : p.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          IconButton(
            tooltip: 'Delete task',
            onPressed: onDelete,
            icon: Icon(Icons.close_rounded, size: 20, color: p.muted),
          ),
        ],
      ),
    );
  }
}

class _AddTaskSheet extends StatefulWidget {
  const _AddTaskSheet();

  @override
  State<_AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<_AddTaskSheet> {
  final _title = TextEditingController();
  String _course = demoAttendanceDefaults.keys.first;
  DateTime _due = DateTime.now().add(const Duration(days: 3));
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
    );
    if (selected != null && mounted) setState(() => _due = selected);
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter what you need to do');
      return;
    }
    Navigator.pop(
      context,
      StudyTask(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        course: _course,
        dueDate: _due,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Add task', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            autofocus: true,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: 'What do you need to do?',
              hintText: 'Finish lab report',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _course,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Subject'),
            items: [
              for (final course in demoAttendanceDefaults.keys)
                DropdownMenuItem(value: course, child: Text(course)),
            ],
            onChanged: (value) => setState(() => _course = value ?? _course),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _chooseDate,
            icon: const Icon(Icons.event_rounded),
            label: Text('Due ${fullDate(_due)}'),
          ),
          const SizedBox(height: 10),
          FilledButton(onPressed: _save, child: const Text('Add task')),
        ],
      ),
    ),
  );
}

class _ResultsPage extends StatefulWidget {
  const _ResultsPage();

  @override
  State<_ResultsPage> createState() => _ResultsPageState();
}

class _ResultsPageState extends State<_ResultsPage>
    with AutomaticKeepAliveClientMixin {
  double _target = 8.5;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: _pagePadding,
      children: [
        Text('CGPA ${demoCgpa.toStringAsFixed(2)}', style: text.headlineLarge),
        const SizedBox(height: 4),
        Text(
          '$demoCompletedCredits credits over ${demoSemesters.length} semesters',
          style: text.bodyMedium,
        ),
        const SizedBox(height: 18),
        AppCard(
          color: p.peach,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Plan this semester', style: text.titleLarge),
              const SizedBox(height: 6),
              Text(
                'An SGPA of ${_target.toStringAsFixed(1)} would make your CGPA '
                '${projectedCgpa(_target).toStringAsFixed(2)}.',
                style: text.bodyLarge,
              ),
              Slider(
                value: _target,
                min: 5,
                max: 10,
                divisions: 50,
                label: _target.toStringAsFixed(1),
                activeColor: p.isDark ? p.accent : p.hero,
                inactiveColor: p.line,
                semanticFormatterCallback: (value) =>
                    'SGPA ${value.toStringAsFixed(1)}',
                onChanged: (value) => setState(() => _target = value),
              ),
            ],
          ),
        ),
        for (final semester in demoSemesters.reversed) ...[
          const SizedBox(height: 12),
          SectionTitle(semester.name),
          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text('SGPA', style: text.titleMedium)),
                    Text(
                      semester.sgpa.toStringAsFixed(2),
                      style: text.titleLarge,
                    ),
                  ],
                ),
                for (final grade in semester.grades) ...[
                  Divider(height: 21, color: p.line),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              grade.course,
                              style: text.bodyLarge!.copyWith(height: 1.3),
                            ),
                            Text(
                              '${grade.credits} credits, ${grade.points} points',
                              style: text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(grade.grade, style: text.titleLarge),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _FeesPage extends StatelessWidget {
  const _FeesPage();

  static const _breakdown = <(String, int)>[
    ('Tuition', 120000),
    ('Development', 15000),
    ('Library and laboratory', 12500),
    ('Student services', 10000),
    ('Examination', 7500),
  ];

  Future<void> _export(BuildContext context, DemoReceipt receipt) async {
    try {
      await PlatformBridge.exportSampleReceipt(
        receiptId: receipt.receiptId,
        studentName: demoStudent.name,
        program: demoStudent.program,
        description: receipt.description,
        amount: formatRupees(receipt.amount),
        paidOn: receipt.paidOn,
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The PDF could not be created. Try again.'),
        ),
      );
    }
  }

  void _showReceipt(BuildContext context, DemoReceipt receipt) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                formatRupees(receipt.amount),
                style: Theme.of(sheet).textTheme.headlineLarge,
              ),
              const SizedBox(height: 10),
              _Fact('For', receipt.description),
              _Fact('Paid on', receipt.paidOn),
              _Fact('Method', receipt.paymentMethod),
              _Fact('Receipt number', receipt.receiptId),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(sheet);
                  _export(context, receipt);
                },
                icon: const Icon(Icons.share_rounded, size: 20),
                label: const Text('Share PDF'),
              ),
              const SizedBox(height: 10),
              Text(
                'Sample receipt. It is not proof of a payment.',
                textAlign: TextAlign.center,
                style: Theme.of(sheet).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return ListView(
      key: const PageStorageKey('fees'),
      padding: _pagePadding,
      children: [
        Text(
          '${formatRupees(demoStudent.balanceDue)} due',
          style: text.headlineLarge,
        ),
        const SizedBox(height: 4),
        Text('Pay by ${demoStudent.dueDate}', style: text.bodyMedium),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: demoStudent.feesPaid / demoStudent.feesBilled,
            minHeight: 10,
            color: p.good,
            backgroundColor: p.lilac,
            semanticsLabel: 'Fees paid',
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${formatRupees(demoStudent.feesPaid)} paid of '
          '${formatRupees(demoStudent.feesBilled)}',
          style: text.bodyMedium!.copyWith(color: p.ink),
        ),
        const SizedBox(height: 14),
        const SectionTitle('Receipts'),
        for (final receipt in demoReceipts)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: AppCard(
              onTap: () => _showReceipt(context, receipt),
              child: Row(
                children: [
                  Icon(Icons.receipt_long_rounded, color: p.ink),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(receipt.description, style: text.titleMedium),
                        const SizedBox(height: 2),
                        Text(receipt.paidOn, style: text.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(formatRupees(receipt.amount), style: text.titleMedium),
                ],
              ),
            ),
          ),
        const SizedBox(height: 6),
        const SectionTitle('What the fee covers'),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            children: [
              for (final (label, amount) in _breakdown)
                _Fact(label, formatRupees(amount)),
              Divider(height: 8, color: p.line),
              _Fact('Total', formatRupees(demoStudent.feesBilled)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'These amounts are fictional. No payment can be made in this demo.',
          textAlign: TextAlign.center,
          style: text.bodySmall,
        ),
      ],
    );
  }
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage({required this.showSample});
  final bool showSample;

  @override
  Widget build(BuildContext context) => ListView(
    padding: _pagePadding,
    children: [
      StudentQrCard(showSample: showSample),
      const SizedBox(height: 14),
      StudentIdCard(showSample: showSample),
      const SizedBox(height: 14),
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Column(
          children: [
            _Fact('School', demoStudent.school),
            _Fact('Year', demoStudent.year),
            const _Fact('Session', '2026–27'),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Text(
        'This student is fictional and is not linked to university records.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: text.bodyMedium)),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: text.titleMedium,
            ),
          ),
        ],
      ),
    );
  }
}
