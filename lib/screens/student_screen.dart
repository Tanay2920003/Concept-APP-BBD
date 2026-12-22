import 'package:flutter/material.dart';

import '../data/app_preferences.dart';
import '../data/bbdu_data.dart';
import '../data/demo_student.dart';
import '../data/student_qr.dart';
import '../data/student_store.dart';
import '../ui/entry_cards.dart';
import '../ui/app_ui.dart';

class StudentScreen extends StatefulWidget {
  const StudentScreen({
    super.key,
    required this.store,
    required this.prefs,
    required this.onOpen,
    required this.onToggleSaved,
    required this.savedIds,
    required this.onOpenStudentCenter,
  });

  final StudentStore store;
  final AppPreferences prefs;
  final ValueChanged<AppEntry> onOpen;
  final ValueChanged<AppEntry> onToggleSaved;
  final Set<String> savedIds;
  final ValueChanged<int> onOpenStudentCenter;

  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  final _search = TextEditingController();
  String _category = 'All';

  static final _categories = <String>[
    'All',
    ...{for (final entry in resources) entry.category},
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final visible = resources
        .where(
          (entry) =>
              (_category == 'All' || entry.category == _category) &&
              (query.isEmpty || entry.searchable.contains(query)),
        )
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 120),
      children: [
        StudentIdCard(
          showSample: widget.prefs.showSampleBadges,
          onTap: () => widget.onOpenStudentCenter(0),
        ),
        const SizedBox(height: 14),
        ListenableBuilder(
          listenable: widget.store,
          builder: (context, _) => _RecordList(
            store: widget.store,
            onOpen: widget.onOpenStudentCenter,
          ),
        ),
        const SizedBox(height: 18),
        const SectionTitle('Student services'),
        const SizedBox(height: 4),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Library, results, hostel…',
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, index) => ChoiceChip(
              label: Text(_categories[index]),
              selected: _category == _categories[index],
              onSelected: (_) => setState(() => _category = _categories[index]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (visible.isEmpty)
          const EmptyState(
            title: 'No matching service',
            body: 'Try another word, or choose All.',
          ),
        for (final entry in visible)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: GenericEntryCard(
              entry: entry,
              isSaved: widget.savedIds.contains(entry.id),
              onOpen: () => widget.onOpen(entry),
              onSave: () => widget.onToggleSaved(entry),
            ),
          ),
      ],
    );
  }
}

class StudentIdCard extends StatelessWidget {
  const StudentIdCard({super.key, required this.showSample, this.onTap});
  final bool showSample;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => HeroPanel(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const StudentAvatar(size: 72),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    demoStudent.name,
                    style: Theme.of(context).textTheme.headlineMedium!
                        .copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    demoStudent.program.replaceAll(' · ', ', '),
                    style: const TextStyle(
                      color: Color(0xE6FFFFFF),
                      fontSize: 14,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 28,
          runSpacing: 12,
          children: [
            _fact('Semester', demoStudent.semester.split(' ').last),
            _fact('Batch', demoStudent.batch),
            _fact('Enrolment', demoStudent.enrollmentId),
          ],
        ),
        if (onTap != null) ...[
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.qr_code_2_rounded),
            label: const Text('Show my QR code'),
          ),
        ],
        if (showSample) ...[
          const SizedBox(height: 16),
          const SamplePill(label: 'Demo card, not valid as identification'),
        ],
      ],
    ),
  );

  Widget _fact(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12.5),
      ),
      const SizedBox(height: 2),
      Text(
        value,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

/// The student's own QR code. It holds their enrolment number and nothing else.
class StudentQrCard extends StatelessWidget {
  const StudentQrCard({super.key, required this.showSample});
  final bool showSample;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return AppCard(
      color: p.tints[1],
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            '${demoStudent.name.split(' ').first}’s QR code',
            style: text.titleLarge,
          ),
          const SizedBox(height: 14),
          Semantics(
            image: true,
            label: 'QR code for enrolment ${demoStudent.enrollmentId}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: CustomPaint(
                size: const Size.square(222),
                painter: _QrPainter(StudentQr(demoStudent.enrollmentId)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            demoStudent.enrollmentId,
            textAlign: TextAlign.center,
            style: text.titleMedium,
          ),
          if (showSample)
            Text(
              'Made from this student’s enrolment number. Demo code, not '
              'valid for entry.',
              textAlign: TextAlign.center,
              style: text.bodyMedium!.copyWith(color: p.ink),
            ),
        ],
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.qr);
  final StudentQr qr;

  @override
  void paint(Canvas canvas, Size size) {
    // Dark on white with a four-module margin in both themes, so it scans.
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final cell = size.width / (StudentQr.size + 8);
    final path = Path();
    for (var y = 0; y < StudentQr.size; y++) {
      for (var x = 0; x < StudentQr.size; x++) {
        if (qr.isDark(x, y)) {
          path.addRect(
            Rect.fromLTWH((x + 4) * cell, (y + 4) * cell, cell, cell),
          );
        }
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF0B3B36)
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(_QrPainter oldDelegate) => false;
}

/// Each record with its current value, so the list answers before it is opened.
class _RecordList extends StatelessWidget {
  const _RecordList({required this.store, required this.onOpen});
  final StudentStore store;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final today = classesOn(now).length;
    final open = store.openTasks.length;
    final rows = <(IconData, String, String, int)>[
      (
        Icons.calendar_month_rounded,
        'Timetable',
        today == 0 ? 'No classes today' : '$today today',
        1,
      ),
      (
        Icons.fact_check_rounded,
        'Attendance',
        '${attendancePercentage(store.attendance)}%',
        3,
      ),
      (
        Icons.workspace_premium_rounded,
        'Results',
        'CGPA ${demoCgpa.toStringAsFixed(2)}',
        4,
      ),
      (
        Icons.checklist_rounded,
        'To-do',
        open == 0 ? 'All done' : '$open open',
        5,
      ),
      (
        Icons.receipt_long_rounded,
        'Fees and receipts',
        '${formatRupees(demoStudent.balanceDue)} due',
        2,
      ),
    ];
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0) Divider(height: 1, indent: 68, color: p.line),
            InkWell(
              onTap: () => onOpen(row.$4),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: p.tints[index % p.tints.length],
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(row.$1, color: p.ink, size: 21),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Text(row.$2, style: text.titleMedium)),
                    Text(row.$3, style: text.bodyMedium),
                    Icon(Icons.chevron_right_rounded, color: p.muted),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
