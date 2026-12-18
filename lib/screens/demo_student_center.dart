import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/demo_student.dart';
import '../services/platform_bridge.dart';

// Match BBDU's current navy-and-crimson identity.
const _ink = Color(0xFF183D35);
const _plum = Color(0xFF183D35);
const _cream = Color(0xFFF7F5EF);
const _lilac = Color(0xFFE9EEE8);
const _peach = Color(0xFFFFF0D3);
const _muted = Color(0xFF65756B);

class DemoStudentCenterScreen extends StatefulWidget {
  const DemoStudentCenterScreen({
    super.key,
    this.initialSection = 0,
    required this.attendance,
    required this.onAttendanceChanged,
  });

  final int initialSection;
  final Map<String, List<int>> attendance;
  final ValueChanged<Map<String, List<int>>> onAttendanceChanged;

  @override
  State<DemoStudentCenterScreen> createState() =>
      _DemoStudentCenterScreenState();
}

class _DemoStudentCenterScreenState extends State<DemoStudentCenterScreen> {
  late int _section;
  late int _academicView;

  @override
  void initState() {
    super.initState();
    final requestedSection = widget.initialSection.clamp(0, 5);
    _section = switch (requestedSection) {
      0 => 0,
      2 => 2,
      _ => 1,
    };
    _academicView = switch (requestedSection) {
      3 => 1,
      4 => 1,
      5 => 2,
      _ => 0,
    };
  }

  Future<void> _exportReceipt(DemoReceipt receipt) async {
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create the sample receipt.')),
      );
    }
  }

  void _showFeeBreakdown() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _cream,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sample annual fee breakdown',
                style: TextStyle(
                  color: _ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Fictional figures for the concept · no payment action',
                style: TextStyle(color: _muted, fontSize: 11),
              ),
              const SizedBox(height: 13),
              const _InfoPanel(
                rows: [
                  ('Tuition', '₹1,20,000'),
                  ('Development', '₹15,000'),
                  ('Library & laboratory', '₹12,500'),
                  ('Examination', '₹7,500'),
                  ('Student services', '₹10,000'),
                  ('Sample billed total', '₹1,65,000'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        backgroundColor: _cream,
        foregroundColor: _ink,
        title: const Text(
          'Student record',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                decoration: BoxDecoration(
                  color: _peach,
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: const Text(
                  'DEMO',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .7,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(
                    value: 0,
                    label: Text('Profile'),
                    icon: Icon(Icons.badge_outlined),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: Text('Academics'),
                    icon: Icon(Icons.school_outlined),
                  ),
                  ButtonSegment(
                    value: 2,
                    label: Text('Fees & receipts'),
                    icon: Icon(Icons.receipt_long_outlined),
                  ),
                ],
                selected: {_section},
                onSelectionChanged: (selection) =>
                    setState(() => _section = selection.first),
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  textStyle: const WidgetStatePropertyAll(
                    TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, .035),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: switch (_section) {
                  0 => const _ProfilePage(key: ValueKey('profile')),
                  1 => _AcademicsPage(
                    key: const ValueKey('academics'),
                    initialView: _academicView,
                    attendance: widget.attendance,
                    onAttendanceChanged: widget.onAttendanceChanged,
                  ),
                  _ => _FeesPage(
                    key: const ValueKey('fees'),
                    onOpenFeePortal: _showFeeBreakdown,
                    onExportReceipt: _exportReceipt,
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: key,
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_ink, _plum],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset('assets/icons/student-card.svg', width: 64),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Aarav Student',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'B.Tech · Computer Science & Engineering',
                          style: TextStyle(
                            color: Color(0xFFE4EBF6),
                            fontSize: 11,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'SAMPLE PROFILE · FICTIONAL DATA',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .55,
                  ),
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'BBDU-DEMO-2025-1042',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .25,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Enrollment number · not linked to university records',
                style: TextStyle(color: Color(0xFFE4EBF6), fontSize: 10),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Row(
          children: [
            Expanded(
              child: _ProfileStat(label: 'Batch', value: '2025–2029'),
            ),
            SizedBox(width: 9),
            Expanded(
              child: _ProfileStat(label: 'Year', value: 'Year 2'),
            ),
            SizedBox(width: 9),
            Expanded(
              child: _ProfileStat(label: 'Current term', value: 'Sem 3'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const _PanelTitle(title: 'Student details'),
        const SizedBox(height: 9),
        const _InfoPanel(
          rows: [
            ('Program', 'B.Tech · Computer Science & Engineering'),
            ('School', 'School of Engineering'),
            ('Enrollment', 'BBDU-DEMO-2025-1042'),
            ('Academic session', '2026–27'),
            ('Record status', 'Demo only · no live student data'),
          ],
        ),
        const SizedBox(height: 14),
        const _NoticePanel(
          icon: Icons.lock_outline_rounded,
          color: _lilac,
          title: 'Private student data stays private',
          body: 'This sample profile is stored in the app source as fictional demo data. Real marks, attendance, identity and fee balances need BBDU’s authorized student service.',
        ),
      ],
    );
  }
}

class _FeesPage extends StatelessWidget {
  const _FeesPage({
    super.key,
    required this.onOpenFeePortal,
    required this.onExportReceipt,
  });

  final VoidCallback onOpenFeePortal;
  final ValueChanged<DemoReceipt> onExportReceipt;

  @override
  Widget build(BuildContext context) {
    final progress = demoStudent.feesPaid / demoStudent.feesBilled;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _ink,
            borderRadius: BorderRadius.circular(23),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Sample fee summary',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  SvgPicture.asset('assets/icons/fee-receipt.svg', width: 34),
                ],
              ),
              const SizedBox(height: 15),
              Text(
                formatRupees(demoStudent.balanceDue),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              const Text(
                'Sample balance due · not a real amount',
                style: TextStyle(color: Color(0xFFE4EBF6), fontSize: 11),
              ),
              const SizedBox(height: 17),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: .18),
                  color: const Color(0xFF95D6B0),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _FeeMiniValue(
                      label: 'Paid',
                      value: formatRupees(demoStudent.feesPaid),
                    ),
                  ),
                  _FeeMiniValue(
                    label: 'Billed',
                    value: formatRupees(demoStudent.feesBilled),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        _NoticePanel(
          icon: Icons.event_available_rounded,
          color: _peach,
          title: 'Demo due date · ${demoStudent.dueDate}',
          body: 'Dates and amounts here are illustrative. Check your official MyCampus account for your actual balance and deadlines.',
        ),
        const SizedBox(height: 18),
        const _PanelTitle(title: 'Sample receipts'),
        const SizedBox(height: 8),
        ...demoReceipts.map(
          (receipt) => Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: _ReceiptCard(
              receipt: receipt,
              onTap: () =>
                  _showReceiptDetails(context, receipt, onExportReceipt),
              onExport: () => onExportReceipt(receipt),
            ),
          ),
        ),
        const SizedBox(height: 5),
        FilledButton.icon(
          onPressed: onOpenFeePortal,
          icon: const Icon(Icons.open_in_new_rounded, size: 17),
          label: const Text('View sample fee breakdown'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFC4E66B),
            foregroundColor: _plum,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        const SizedBox(height: 10),
        const Center(
          child: Text(
            'Payments are never simulated in this demo.',
            style: TextStyle(color: _muted, fontSize: 10),
          ),
        ),
      ],
    );
  }
}

class _AcademicsPage extends StatefulWidget {
  const _AcademicsPage({
    super.key,
    this.initialView = 0,
    required this.attendance,
    required this.onAttendanceChanged,
  });

  final int initialView;
  final Map<String, List<int>> attendance;
  final ValueChanged<Map<String, List<int>>> onAttendanceChanged;

  @override
  State<_AcademicsPage> createState() => _AcademicsPageState();
}

class _AcademicsPageState extends State<_AcademicsPage> {
  String _day = demoWeekdayFor(DateTime.now());
  late int _view;
  late Map<String, List<int>> _attendance;
  final _timetableAnchor = GlobalKey();
  final _gradesAnchor = GlobalKey();
  final _plannerAnchor = GlobalKey();
  List<_StudyTask> _tasks = <_StudyTask>[];
  bool _tasksLoading = true;

  static const _courses = <(String, String)>[
    ('Data Structures', 'A · 8.7'),
    ('Discrete Mathematics', 'A− · 8.3'),
    ('Digital Electronics', 'B+ · 7.8'),
    ('Communication Skills', 'A · 9.0'),
  ];

  @override
  void initState() {
    super.initState();
    _view = widget.initialView.clamp(0, 2);
    _attendance = copyDemoAttendance(widget.attendance);
    _loadTasks();
    if (_view > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpTo(_view));
    }
  }

  @override
  void didUpdateWidget(covariant _AcademicsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.attendance, oldWidget.attendance)) {
      _attendance = copyDemoAttendance(widget.attendance);
    }
  }

  void _recordAttendance(String course, bool present) {
    final record = _attendance[course] ?? <int>[0, 0];
    final next = copyDemoAttendance(_attendance);
    next[course] = <int>[record[0] + (present ? 1 : 0), record[1] + 1];
    setState(() => _attendance = next);
    widget.onAttendanceChanged(copyDemoAttendance(next));
    PlatformBridge.saveAttendance(jsonEncode(next));
  }

  void _resetAttendance() {
    final defaults = copyDemoAttendance(demoAttendanceDefaults);
    setState(() => _attendance = defaults);
    widget.onAttendanceChanged(copyDemoAttendance(defaults));
    PlatformBridge.saveAttendance(jsonEncode(defaults));
  }

  void _jumpTo(int view) {
    setState(() => _view = view);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final anchor = switch (view) {
        1 => _gradesAnchor,
        2 => _plannerAnchor,
        _ => _timetableAnchor,
      };
      final target = anchor.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeInOutCubic,
          alignment: .08,
        );
      }
    });
  }

  Future<void> _loadTasks() async {
    final encoded = await PlatformBridge.loadStudyTasks();
    List<_StudyTask> loaded = <_StudyTask>[];
    if (encoded != null) {
      try {
        loaded = (jsonDecode(encoded) as List<dynamic>)
            .map(
              (value) =>
                  _StudyTask.fromJson(Map<String, dynamic>.from(value as Map)),
            )
            .toList();
      } catch (_) {
        loaded = <_StudyTask>[];
      }
    }
    if (!mounted) return;
    setState(() {
      _tasks = loaded;
      _tasksLoading = false;
    });
  }

  Future<void> _persistTasks() async {
    await PlatformBridge.saveStudyTasks(
      jsonEncode(_tasks.map((task) => task.toJson()).toList()),
    );
  }

  Future<void> _addTask() async {
    final task = await showModalBottomSheet<_StudyTask>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _cream,
      builder: (_) => const _AddStudyTaskSheet(),
    );
    if (task == null || !mounted) return;
    setState(() => _tasks = [..._tasks, task]);
    await _persistTasks();
  }

  void _toggleTask(_StudyTask task, bool? checked) {
    setState(() {
      _tasks = _tasks
          .map(
            (item) => item.id == task.id
                ? item.copyWith(isDone: checked ?? false)
                : item,
          )
          .toList();
    });
    _persistTasks();
  }

  void _deleteTask(_StudyTask task) {
    setState(() => _tasks.removeWhere((item) => item.id == task.id));
    _persistTasks();
  }

  @override
  Widget build(BuildContext context) {
    final classes = demoWeeklySchedule[_day] ?? const <DemoClass>[];
    final sortedTasks = _tasks.toList()
      ..sort((a, b) {
        if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
        return a.dueDate.compareTo(b.dueDate);
      });
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 0,
                label: Text('Timetable'),
                icon: Icon(Icons.calendar_month_outlined),
              ),
              ButtonSegment(
                value: 1,
                label: Text('Grades'),
                icon: Icon(Icons.bar_chart_rounded),
              ),
              ButtonSegment(
                value: 2,
                label: Text('Planner'),
                icon: Icon(Icons.checklist_rounded),
              ),
            ],
            selected: {_view},
            onSelectionChanged: (selection) => _jumpTo(selection.first),
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
              textStyle: WidgetStatePropertyAll(
                TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
            children: [
              KeyedSubtree(
                key: _timetableAnchor,
                child: const _PanelTitle(title: 'Weekly timetable'),
              ),
              const SizedBox(height: 4),
              const Text(
                'Sample Semester 3 schedule · fictional demo data',
                style: TextStyle(color: _muted, fontSize: 11),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children:
                      const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                          .map(
                            (day) => Padding(
                              padding: EdgeInsets.only(right: 7),
                              child: ChoiceChip(
                                label: Text(day),
                                selected: _day == day,
                                onSelected: (_) => setState(() => _day = day),
                              ),
                            ),
                          )
                          .toList(),
                ),
              ),
              const SizedBox(height: 7),
              if (classes.isEmpty)
                const _NoticePanel(
                  icon: Icons.event_available_outlined,
                  color: _lilac,
                  title: 'No sample classes',
                  body: 'There are no demo sessions listed for this day.',
                )
              else
                ...classes.map((item) => _SampleClassTile(item: item)),
              const SizedBox(height: 22),
              KeyedSubtree(
                key: _gradesAnchor,
                child: const _PanelTitle(
                  title: 'Current courses · sample grades',
                ),
              ),
              const SizedBox(height: 8),
              _InfoPanel(rows: _courses),
              const SizedBox(height: 21),
              const _PanelTitle(title: 'Upcoming academic dates'),
              const SizedBox(height: 8),
              const _InfoPanel(
                rows: [
                  ('18 Jan 2027', 'Mid-term assessment · sample'),
                  ('12 Apr 2027', 'End-term assessment · sample'),
                  ('30 Apr 2027', 'Semester closes · sample'),
                ],
              ),
              const SizedBox(height: 22),
              KeyedSubtree(
                key: _plannerAnchor,
                child: Row(
                  children: [
                    const Expanded(
                      child: _PanelTitle(title: 'My study planner'),
                    ),
                    TextButton.icon(
                      onPressed: _tasksLoading ? null : _addTask,
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('Add task'),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 2, bottom: 8),
                child: Text(
                  'Private to this device · saved locally',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ),
              if (!_tasksLoading && _tasks.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${_tasks.where((task) => !task.isDone).length} remaining · ${_tasks.where((task) => task.isDone).length} completed',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (_tasksLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else if (_tasks.isEmpty)
                _NoticePanel(
                  icon: Icons.checklist_rounded,
                  color: _lilac,
                  title: 'Make a plan that fits your week',
                  body: 'Add an assignment, revision session or reminder. Check it off when it is done.',
                )
              else
                ...sortedTasks.map(
                  (task) => _StudyTaskTile(
                    key: ValueKey(task.id),
                    task: task,
                    onChanged: (checked) => _toggleTask(task, checked),
                    onDelete: () => _deleteTask(task),
                  ),
                ),
              const SizedBox(height: 12),
              const _NoticePanel(
                icon: Icons.info_outline_rounded,
                color: _peach,
                title: 'Fictional academic record',
                body: 'This timetable and these grades are examples for the concept. They are not linked to university systems or a real student.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StudyTask {
  const _StudyTask({
    required this.id,
    required this.title,
    required this.course,
    required this.dueDate,
    this.isDone = false,
  });

  final String id;
  final String title;
  final String course;
  final DateTime dueDate;
  final bool isDone;

  _StudyTask copyWith({bool? isDone}) => _StudyTask(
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

  factory _StudyTask.fromJson(Map<String, dynamic> json) => _StudyTask(
    id: json['id'] as String,
    title: json['title'] as String,
    course: json['course'] as String,
    dueDate: DateTime.parse(json['dueDate'] as String),
    isDone: json['isDone'] as bool? ?? false,
  );
}

class _AddStudyTaskSheet extends StatefulWidget {
  const _AddStudyTaskSheet();

  @override
  State<_AddStudyTaskSheet> createState() => _AddStudyTaskSheetState();
}

class _AddStudyTaskSheetState extends State<_AddStudyTaskSheet> {
  final _titleController = TextEditingController();
  String _course = 'Data Structures';
  DateTime _dueDate = DateTime.now().add(const Duration(days: 3));

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate.isBefore(now) ? now : _dueDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
      builder: (context, child) => Theme(
        data: Theme.of(context)
            .copyWith(colorScheme: const ColorScheme.light(primary: _ink)),
        child: child!,
      ),
    );
    if (selected != null) setState(() => _dueDate = selected);
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    Navigator.of(context).pop(
      _StudyTask(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        course: _course,
        dueDate: _dueDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel =
        '${_dueDate.day} ${_monthName(_dueDate.month)} ${_dueDate.year}';
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add a study task',
              style: TextStyle(
                color: _ink,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleController,
              autofocus: true,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'What do you need to do?',
                hintText: 'e.g. Finish lab report',
              ),
            ),
            const SizedBox(height: 4),
            DropdownButtonFormField<String>(
              initialValue: _course,
              decoration: const InputDecoration(labelText: 'Subject'),
              items: _AcademicsPageState._courses
                  .map(
                    (course) => DropdownMenuItem(
                      value: course.$1,
                      child: Text(course.$1),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _course = value ?? _course),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _chooseDate,
              icon: const Icon(Icons.event_outlined),
              label: Text('Due $dateLabel'),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Save task on this device'),
              ),
            ),
            const SizedBox(height: 4),
            const Center(
              child: Text(
                'This planner is private to this demo installation.',
                style: TextStyle(color: _muted, fontSize: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudyTaskTile extends StatelessWidget {
  const _StudyTaskTile({
    super.key,
    required this.task,
    required this.onChanged,
    required this.onDelete,
  });
  final _StudyTask task;
  final ValueChanged<bool?> onChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Checkbox(value: task.isDone, onChanged: onChanged, activeColor: _ink),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: TextStyle(
                    color: task.isDone ? _muted : _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    decoration: task.isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${task.course} · Due ${task.dueDate.day} ${_monthName(task.dueDate.month)}',
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Delete task',
          onPressed: onDelete,
          icon: const Icon(Icons.close_rounded, size: 18, color: _muted),
        ),
      ],
    ),
  );
}

String _monthName(int month) => const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
][month - 1];

class _SampleClassTile extends StatelessWidget {
  const _SampleClassTile({required this.item});
  final DemoClass item;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 13),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0xFFD9DFD4))),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 78,
          child: Text(
            item.time,
            style: const TextStyle(
              color: Color(0xFF183D35),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: const TextStyle(
                  color: Color(0xFF183D35),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item.location,
                style: const TextStyle(color: Color(0xFF65756B), fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

void _showReceiptDetails(
  BuildContext context,
  DemoReceipt receipt,
  ValueChanged<DemoReceipt> onExport,
) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: _cream,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SvgPicture.asset('assets/icons/fee-receipt.svg', width: 42),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Sample receipt',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _DetailLine(label: 'Receipt number', value: receipt.receiptId),
            _DetailLine(label: 'Paid on', value: receipt.paidOn),
            _DetailLine(label: 'Description', value: receipt.description),
            _DetailLine(label: 'Method', value: receipt.paymentMethod),
            _DetailLine(
              label: 'Sample amount',
              value: formatRupees(receipt.amount),
            ),
            const SizedBox(height: 9),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onExport(receipt);
                },
                icon: const Icon(Icons.ios_share_rounded, size: 17),
                label: const Text('Create / share sample PDF'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFC4E66B),
                  foregroundColor: _plum,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'Not evidence of an actual payment.',
                style: TextStyle(color: _muted, fontSize: 10),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReceiptCard extends StatelessWidget {
  const _ReceiptCard({
    required this.receipt,
    required this.onTap,
    required this.onExport,
  });

  final DemoReceipt receipt;
  final VoidCallback onTap;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 12, 7, 12),
          child: Row(
            children: [
              SvgPicture.asset('assets/icons/fee-receipt.svg', width: 37),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      receipt.description,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${receipt.receiptId}  ·  ${receipt.paidOn}',
                      style: const TextStyle(color: _muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatRupees(receipt.amount),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Share sample PDF receipt',
                    onPressed: onExport,
                    visualDensity: VisualDensity.compact,
                    iconSize: 18,
                    icon: const Icon(Icons.ios_share_rounded, color: _plum),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _lilac,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: _ink,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
        ],
      ),
    );
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: const TextStyle(
      color: _ink,
      fontSize: 16,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.rows});
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      child: Column(
        children: rows
            .map((row) => _DetailLine(label: row.$1, value: row.$2))
            .toList(),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: _ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoticePanel extends StatelessWidget {
  const _NoticePanel({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(17),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _ink, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeeMiniValue extends StatelessWidget {
  const _FeeMiniValue({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),
      Text(
        label,
        style: const TextStyle(color: Color(0xFFE4EBF6), fontSize: 10),
      ),
    ],
  );
}

