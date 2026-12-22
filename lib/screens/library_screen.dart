import 'package:flutter/material.dart';

import '../data/app_preferences.dart';
import '../data/bbdu_data.dart';
import '../data/demo_student.dart';
import '../data/library_info.dart';
import '../data/student_store.dart';
import '../ui/app_ui.dart';
import '../ui/entry_cards.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({
    super.key,
    required this.store,
    required this.showSample,
    required this.savedIds,
    required this.onOpen,
    required this.onToggleSaved,
  });

  final StudentStore store;
  final bool showSample;
  final Set<String> savedIds;
  final ValueChanged<AppEntry> onOpen;
  final ValueChanged<AppEntry> onToggleSaved;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final status = libraryStatus(now);
    return Scaffold(
      appBar: AppBar(title: const Text('Campus library')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
        children: [
          HeroPanel(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        status.message,
                        style: text.headlineMedium!.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Monday to Friday, plus the second and fifth '
                        'Saturday. Closed on university holidays.',
                        style: TextStyle(
                          color: Color(0xE6FFFFFF),
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                MoodFace(mood: status.open ? 1 : .1, size: 64),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final (index, (value, label)) in const [
                ('35,000+', 'books'),
                ('113', 'journals'),
                ('6', 'e-databases'),
              ].indexed) ...[
                if (index > 0) const SizedBox(width: 10),
                Expanded(
                  child: AppCard(
                    color: p.tints[index + 1],
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 14,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        children: [
                          Text(value, style: text.titleLarge),
                          Text(
                            label,
                            style: text.bodyMedium!.copyWith(color: p.ink),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          const SectionTitle('Your borrowed books'),
          if (showSample)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Sample loans, not linked to a library account.',
                style: text.bodySmall,
              ),
            ),
          ListenableBuilder(
            listenable: store,
            builder: (context, _) => Column(
              children: [
                for (final loan in demoLoans)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _LoanCard(loan: loan, now: now, store: store),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const SectionTitle('Library services'),
          for (final entry in resources.where((e) => e.category == 'Library'))
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: GenericEntryCard(
                entry: entry,
                isSaved: savedIds.contains(entry.id),
                onOpen: () => onOpen(entry),
                onSave: () => onToggleSaved(entry),
              ),
            ),
        ],
      ),
    );
  }
}

class _LoanCard extends StatelessWidget {
  const _LoanCard({required this.loan, required this.now, required this.store});
  final LibraryLoan loan;
  final DateTime now;
  final StudentStore store;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final due = loan.dueDate(now);
    final added = store.openTasks.any((task) => task.id == loan.id);
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 38,
            height: 52,
            decoration: BoxDecoration(
              color: subjectColor(loan.title),
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(4),
                right: Radius.circular(10),
              ),
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              color: Color(0xFF1B2B2A),
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(loan.title, style: text.titleMedium),
                Text(loan.author, style: text.bodySmall),
                const SizedBox(height: 4),
                Text(
                  'Return by ${shortDate(due)}',
                  style: text.bodyMedium!.copyWith(
                    color: loan.dueInDays <= 2 ? p.alert : p.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filledTonal(
            tooltip: added ? 'On your to-do list' : 'Add return to to-do',
            style: IconButton.styleFrom(
              backgroundColor: added ? p.mint : p.accent,
              foregroundColor: added ? p.ink : p.onAccent,
              disabledBackgroundColor: p.mint,
              disabledForegroundColor: p.ink,
              minimumSize: const Size(48, 48),
            ),
            onPressed: added
                ? null
                : () {
                    // A finished reminder for this loan is replaced.
                    final task = StudyTask(
                      id: loan.id,
                      title: 'Return ${loan.title}',
                      course: 'Library',
                      dueDate: due,
                    );
                    store
                      ..removeTask(task)
                      ..addTask(task);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(content: Text('Added to your to-do')),
                      );
                  },
            icon: Icon(added ? Icons.check_rounded : Icons.add_task_rounded),
          ),
        ],
      ),
    );
  }
}
