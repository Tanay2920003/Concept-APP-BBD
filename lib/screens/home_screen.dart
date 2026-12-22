import 'dart:async';

import 'package:flutter/material.dart';

import '../data/app_preferences.dart';
import '../data/bbdu_data.dart';
import '../data/demo_student.dart';
import '../data/student_store.dart';
import '../ui/app_ui.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.prefs,
    required this.onSearch,
    required this.onSaved,
    required this.savedCount,
    required this.onOpenStudentCenter,
    required this.onOpenMap,
    required this.onRefresh,
    required this.latestNotices,
    required this.noticeSourceLabel,
    required this.onOpen,
    required this.onAllNotices,
    required this.onToggleSaved,
    required this.savedIds,
    this.clock = DateTime.now,
  });

  final StudentStore store;
  final AppPreferences prefs;
  final VoidCallback onSearch;
  final VoidCallback onSaved;
  final int savedCount;
  final ValueChanged<int> onOpenStudentCenter;
  final VoidCallback onOpenMap;
  final Future<void> Function() onRefresh;
  final List<AppEntry> latestNotices;
  final String noticeSourceLabel;
  final ValueChanged<AppEntry> onOpen;
  final VoidCallback onAllNotices;
  final ValueChanged<AppEntry> onToggleSaved;
  final Set<String> savedIds;
  final DateTime Function() clock;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    // Keeps "starts in" and class progress honest while Home stays open.
    _ticker = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) => _buildPage(context),
  );

  Widget _buildPage(BuildContext context) {
    final p = AppPalette.of(context);
    final now = widget.clock();
    final store = widget.store;
    final prefs = widget.prefs;
    final gap = prefs.compactCards ? 8.0 : 14.0;
    final next = currentOrNextClass(now);
    final later = classesOn(now)
        .where((item) => item.start.isAfter(now) && item.start != next?.start)
        .toList();
    final topInset = MediaQuery.paddingOf(context).top;

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: widget.onRefresh,
          edgeOffset: topInset,
          color: p.onAccent,
          backgroundColor: p.accent,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 120),
            children: [
              _Header(
                now: now,
                prefs: prefs,
                topInset: topInset,
                savedCount: widget.savedCount,
                onSearch: widget.onSearch,
                onSaved: widget.onSaved,
                onProfile: () => widget.onOpenStudentCenter(0),
                next: prefs.showClassReminders ? next : null,
                onOpenTimetable: () => widget.onOpenStudentCenter(1),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (prefs.showClassReminders && later.isNotEmpty) ...[
                      SizedBox(height: gap),
                      _LaterToday(
                        classes: later,
                        onTap: () => widget.onOpenStudentCenter(1),
                      ),
                    ],
                    SizedBox(height: gap),
                    _AttendanceGlance(
                      attendance: store.attendance,
                      onTap: () => widget.onOpenStudentCenter(3),
                    ),
                    SizedBox(height: gap),
                    _DueSoon(
                      store: store,
                      now: now,
                      onOpenPlanner: () => widget.onOpenStudentCenter(5),
                    ),
                    if (prefs.showClassReminders) ...[
                      SizedBox(height: gap),
                      _FeeGlance(onTap: () => widget.onOpenStudentCenter(2)),
                    ],
                    SizedBox(height: gap + 6),
                    _Shortcuts(
                      items: [
                        (
                          Icons.calendar_month_rounded,
                          'Timetable',
                          () => widget.onOpenStudentCenter(1),
                        ),
                        (
                          Icons.workspace_premium_rounded,
                          'Results',
                          () => widget.onOpenStudentCenter(4),
                        ),
                        (
                          Icons.receipt_long_rounded,
                          'Receipts',
                          () => widget.onOpenStudentCenter(2),
                        ),
                        (Icons.map_rounded, 'Map', widget.onOpenMap),
                      ],
                    ),
                    SizedBox(height: gap),
                    SectionTitle(
                      'University notices',
                      action: 'See all',
                      onAction: widget.onAllNotices,
                    ),
                    Text(
                      widget.noticeSourceLabel,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    if (widget.latestNotices.isEmpty)
                      const AppCard(
                        child: Text('No notices saved. Pull down to refresh.'),
                      )
                    else
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (final (index, entry)
                                in widget.latestNotices.take(3).indexed) ...[
                              if (index > 0) Divider(height: 1, color: p.line),
                              _NoticeRow(
                                entry: entry,
                                isSaved: widget.savedIds.contains(entry.id),
                                onTap: () => widget.onOpen(entry),
                                onSave: () => widget.onToggleSaved(entry),
                              ),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),
                    Text(
                      'Independent demo, not affiliated with BBDU. '
                      'The student and all records are fictional.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Keeps the status bar legible while content scrolls under it.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: topInset,
          child: ColoredBox(color: p.cream),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.now,
    required this.prefs,
    required this.topInset,
    required this.savedCount,
    required this.onSearch,
    required this.onSaved,
    required this.onProfile,
    required this.next,
    required this.onOpenTimetable,
  });

  final DateTime now;
  final AppPreferences prefs;
  final double topInset;
  final int savedCount;
  final VoidCallback onSearch;
  final VoidCallback onSaved;
  final VoidCallback onProfile;
  final ScheduledClass? next;
  final VoidCallback onOpenTimetable;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final greeting = switch (now.hour) {
      < 12 => 'Morning',
      < 17 => 'Hey',
      _ => 'Evening',
    };
    final upcoming = next;
    final left = classesOn(now).where((item) => item.end.isAfter(now)).length;
    final plan = switch (left) {
      0 => 'No more classes today. Enjoy your free time!',
      1 => 'Just one class to go today.',
      _ => '$left classes to go today. You’ve got this!',
    };
    return Padding(
      padding: EdgeInsets.fromLTRB(18, topInset + 12, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: 'Open student ID',
                child: InkWell(
                  onTap: onProfile,
                  customBorder: const CircleBorder(),
                  child: const StudentAvatar(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: prefs.showSampleBadges
                      ? const SamplePill(onHero: false)
                      : null,
                ),
              ),
              IconButton(
                tooltip: 'Search',
                onPressed: onSearch,
                icon: const Icon(Icons.search_rounded),
              ),
              IconButton(
                tooltip: 'Saved items',
                onPressed: onSaved,
                icon: Badge(
                  isLabelVisible: savedCount > 0,
                  label: Text('$savedCount'),
                  backgroundColor: p.accent,
                  textColor: p.onAccent,
                  child: const Icon(Icons.bookmark_border_rounded),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '$greeting, ${demoStudent.name.split(' ').first}',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 4),
          Text(
            '${_weekdays[now.weekday - 1]}, ${shortDate(now)}\n$plan',
            style: Theme.of(context).textTheme.bodyLarge!
                .copyWith(color: p.muted),
          ),
          if (upcoming != null) ...[
            const SizedBox(height: 18),
            _ClassCard(item: upcoming, now: now, onTap: onOpenTimetable),
          ],
        ],
      ),
    );
  }
}

const _weekdays = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', //
  'Friday', 'Saturday', 'Sunday',
];

String _duration(Duration value) {
  final minutes = (value.inSeconds / 60).ceil();
  if (minutes < 60) return '$minutes min';
  final rest = minutes % 60;
  return rest == 0 ? '${minutes ~/ 60} h' : '${minutes ~/ 60} h $rest min';
}

/// The current or next class: the one bright block on the page.
class _ClassCard extends StatelessWidget {
  const _ClassCard({
    required this.item,
    required this.now,
    required this.onTap,
  });

  final ScheduledClass item;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final ongoing = item.isOngoing(now);
    final days = daysBetween(now, item.start);
    final when = ongoing
        ? 'In class, ends in ${_duration(item.end.difference(now))}'
        : days == 0
        ? 'Next class in ${_duration(item.start.difference(now))}'
        : 'Next class ${days == 1 ? 'tomorrow' : 'on ${_weekdays[item.start.weekday - 1]}'}';
    final text = Theme.of(context).textTheme;
    return Material(
      color: p.accent,
      borderRadius: BorderRadius.circular(32),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(when, style: text.titleMedium!.copyWith(color: p.onAccent)),
              const SizedBox(height: 18),
              Text(
                item.details.title,
                style: text.headlineLarge!.copyWith(color: p.onAccent),
              ),
              if (ongoing) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: item.progress(now),
                    minHeight: 8,
                    color: p.onAccent,
                    backgroundColor: p.onAccent.withValues(alpha: .18),
                    semanticsLabel: 'Class progress',
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 18,
                runSpacing: 6,
                children: [
                  _IconText(Icons.schedule_rounded, item.details.time),
                  _IconText(Icons.meeting_room_outlined, item.details.room),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconText extends StatelessWidget {
  const _IconText(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: p.onAccent),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: p.onAccent,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _LaterToday extends StatelessWidget {
  const _LaterToday({required this.classes, required this.onTap});
  final List<ScheduledClass> classes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return AppCard(
      color: p.tints[4],
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Later today', style: text.bodySmall),
          for (final item in classes)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 24,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: subjectColor(item.details.title),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  SizedBox(
                    width: 58,
                    child: Text(
                      item.details.time.split('–').first,
                      style: text.titleMedium,
                    ),
                  ),
                  Expanded(
                    child: Text(item.details.title, style: text.bodyLarge),
                  ),
                  const SizedBox(width: 8),
                  Text(item.details.room, style: text.bodySmall),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AttendanceGlance extends StatelessWidget {
  const _AttendanceGlance({required this.attendance, required this.onTap});
  final Map<String, List<int>> attendance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final overall = attendancePercentage(attendance);
    final short = attendance.entries
        .where((e) => classesNeeded(e.value[0], e.value[1]) > 0)
        .toList();
    final String advice;
    if (short.isEmpty) {
      advice = 'You’re on track in every subject. Nice work!';
    } else if (short.length == 1) {
      final need = classesNeeded(short.first.value[0], short.first.value[1]);
      advice =
          'Make the next $need ${short.first.key} '
          '${need == 1 ? 'class' : 'classes'} and you’re back at '
          '$attendanceTarget%.';
    } else {
      advice =
          '${short.length} subjects need some love to reach '
          '$attendanceTarget%.';
    }
    return AppCard(
      color: p.tints[2],
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Attendance', style: text.titleMedium)),
              Text('$overall%', style: text.titleLarge),
            ],
          ),
          const SizedBox(height: 8),
          AttendanceBar(percent: overall.toDouble(), track: p.card),
          const SizedBox(height: 10),
          Row(
            children: [
              MoodFace(mood: short.isEmpty ? 1 : -.2, size: 44),
              const SizedBox(width: 12),
              Expanded(child: Text(advice, style: text.bodyLarge)),
            ],
          ),
        ],
      ),
    );
  }
}

/// The next task, tickable in place, and the next academic date.
class _DueSoon extends StatelessWidget {
  const _DueSoon({
    required this.store,
    required this.now,
    required this.onOpenPlanner,
  });

  final StudentStore store;
  final DateTime now;
  final VoidCallback onOpenPlanner;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final open = store.openTasks;
    final exam = demoAcademicDates
        .where(
          (item) =>
              item.title.contains('exam') && daysBetween(now, item.date) >= 0,
        )
        .firstOrNull;
    return AppCard(
      color: p.tints[1],
      onTap: onOpenPlanner,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Due soon', style: text.titleMedium)),
              Text(
                open.isEmpty ? 'All done' : '${open.length} open',
                style: text.bodySmall,
              ),
            ],
          ),
          if (open.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'You’re all caught up. Tap to plan ahead.',
                style: text.bodyMedium,
              ),
            ),
          for (final task in open.take(2))
            Row(
              children: [
                Transform.translate(
                  offset: const Offset(-10, 0),
                  child: Checkbox(
                    value: false,
                    semanticLabel: 'Mark ${task.title} done',
                    side: BorderSide(color: p.muted, width: 1.6),
                    onChanged: (_) {
                      store.toggleTask(task);
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text('Nice, that’s done: ${task.title}'),
                            persist: false,
                            action: SnackBarAction(
                              label: 'Undo',
                              onPressed: () => store.toggleTask(task),
                            ),
                          ),
                        );
                    },
                  ),
                ),
                Expanded(
                  child: Text(
                    task.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyLarge,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  daysBetween(now, task.dueDate) < 0
                      ? 'Overdue'
                      : relativeDay(task.dueDate, now),
                  style: text.bodySmall!.copyWith(
                    color: daysBetween(now, task.dueDate) <= 1
                        ? p.alert
                        : p.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          if (exam != null) ...[
            Divider(height: 20, color: p.ink.withValues(alpha: .12)),
            Row(
              children: [
                Icon(Icons.event_rounded, size: 20, color: p.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${exam.title} start ${shortDate(exam.date)}',
                    style: text.bodyLarge,
                  ),
                ),
                Text(
                  switch (daysBetween(now, exam.date)) {
                    0 => 'Today',
                    1 => 'Tomorrow',
                    final days => 'in $days days',
                  },
                  style: text.bodySmall!.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FeeGlance extends StatelessWidget {
  const _FeeGlance({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return AppCard(
      color: p.tints[3],
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Fees', style: text.titleMedium),
                const SizedBox(height: 3),
                Text('Due by ${demoStudent.dueDate}', style: text.bodyMedium),
              ],
            ),
          ),
          Text(formatRupees(demoStudent.balanceDue), style: text.titleLarge),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right_rounded, color: p.muted),
        ],
      ),
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.items});
  final List<(IconData, String, VoidCallback)> items;

  static const _tiles = [
    Color(0xFFFFCB45),
    Color(0xFF82C6FF),
    Color(0xFF62D6AA),
    Color(0xFFF5A3C4),
  ];

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Row(
      children: [
        for (final (index, (icon, label, onTap)) in items.indexed)
          Expanded(
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: _tiles[index % _tiles.length],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        icon,
                        color: const Color(0xFF1B2B2A),
                        size: 26,
                      ),
                    ),
                    const SizedBox(height: 7),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: TextStyle(
                          color: p.ink,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({
    required this.entry,
    required this.isSaved,
    required this.onTap,
    required this.onSave,
  });

  final AppEntry entry;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    entry.subtitle.split('·').last.trim(),
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: isSaved ? 'Remove saved notice' : 'Save notice',
              onPressed: onSave,
              icon: Icon(
                isSaved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: isSaved ? p.ink : p.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
