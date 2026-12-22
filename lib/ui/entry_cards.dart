import 'package:flutter/material.dart';

import '../data/app_preferences.dart';
import '../data/bbdu_data.dart';
import '../data/campus_locations.dart';
import 'app_ui.dart';

class ProgramCard extends StatelessWidget {
  const ProgramCard({
    super.key,
    required this.entry,
    required this.isSaved,
    required this.onOpen,
    required this.onSave,
    this.palette,
    this.compact = false,
  });
  final AppEntry entry;
  final bool isSaved;
  final VoidCallback onOpen;
  final VoidCallback onSave;
  final AppPalette? palette;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = palette ?? AppPalette.of(context);
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: EdgeInsets.all(compact ? 12 : 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: p.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: p.tintFor(entry.category),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(entry.icon, color: p.ink, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.muted, fontSize: 12.5),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 5,
                      children: [
                        EntryTag(
                          label: entry.level == 'PG'
                              ? 'Postgraduate'
                              : entry.level == 'PhD'
                              ? 'Doctoral'
                              : 'Undergraduate',
                          color: p.lilac,
                          foreground: p.ink,
                        ),
                        if (entry.duration != null)
                          EntryTag(
                            label: entry.duration!,
                            color: p.mint,
                            foreground: p.ink,
                          ),
                        if (entry.programFee != null)
                          EntryTag(
                            label: entry.programFee!,
                            color: p.peach,
                            foreground: p.ink,
                          ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      entry.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.muted,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isSaved ? 'Remove saved item' : 'Save program',
                visualDensity: VisualDensity.compact,
                onPressed: onSave,
                icon: Icon(
                  isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: isSaved ? p.ink : p.muted,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GenericEntryCard extends StatelessWidget {
  const GenericEntryCard({
    super.key,
    required this.entry,
    required this.isSaved,
    required this.onOpen,
    required this.onSave,
  });
  final AppEntry entry;
  final bool isSaved;
  final VoidCallback onOpen;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 13, 8, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: p.tintFor(entry.category),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(entry.icon, color: p.ink, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        color: p.ink,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: p.muted),
                    ),
                    const SizedBox(height: 7),
                    EntryTag(
                      label: entry.category,
                      color: p.tintFor(entry.category),
                      foreground: p.ink,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 3),
              IconButton(
                tooltip: isSaved ? 'Remove saved item' : 'Save item',
                visualDensity: VisualDensity.compact,
                onPressed: onSave,
                icon: Icon(
                  isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: isSaved ? p.ink : p.muted,
                  size: 19,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EntryTag extends StatelessWidget {
  const EntryTag({
    super.key,
    required this.label,
    required this.color,
    required this.foreground,
  });
  final String label;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MoodFace(mood: .5, size: 72),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.ink,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.muted, fontSize: 13.5, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

void showEntryDetails(
  BuildContext context, {
  required AppEntry entry,
  required bool isSaved,
  required VoidCallback onToggleSaved,
  required VoidCallback onOpen,
}) {
  var currentlySaved = isSaved;
  final p = AppPalette.of(context);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(27)),
    ),
    builder: (context) => StatefulBuilder(
      builder: (context, setModalState) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.66,
        minChildSize: 0.42,
        maxChildSize: 0.92,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Center(
              child: Container(
                width: 39,
                height: 4,
                decoration: BoxDecoration(
                  color: p.line,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      EntryTag(
                        label: entry.category,
                        color: p.lilac,
                        foreground: p.ink,
                      ),
                      const SizedBox(height: 11),
                      Text(
                        entry.title,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: currentlySaved ? 'Remove saved item' : 'Save item',
                  onPressed: () {
                    setModalState(() => currentlySaved = !currentlySaved);
                    onToggleSaved();
                  },
                  icon: Icon(
                    currentlySaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: currentlySaved ? p.ink : p.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              entry.subtitle,
              style: TextStyle(
                color: p.muted,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              entry.description,
              style: TextStyle(color: p.ink, fontSize: 15, height: 1.5),
            ),
            if (entry.duration != null) ...[
              const SizedBox(height: 17),
              _DetailRow(
                icon: Icons.schedule_rounded,
                title: 'Duration',
                value: entry.duration!,
              ),
            ],
            if (entry.programFee != null) ...[
              const SizedBox(height: 12),
              _DetailRow(
                icon: Icons.payments_outlined,
                title: 'Published program fee',
                value: entry.programFee!,
              ),
            ],
            if (entry.eligibility != null) ...[
              const SizedBox(height: 12),
              _DetailRow(
                icon: Icons.checklist_rounded,
                title: 'Eligibility',
                value: entry.eligibility!,
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                onOpen();
              },
              icon: Icon(
                entry.type == EntryType.place
                    ? Icons.map_outlined
                    : Icons.arrow_forward_rounded,
                size: 18,
              ),
              label: Text(
                entry.type == EntryType.place && hasMapPin(entry.id)
                    ? 'Show on map'
                    : 'See full details',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.of(context).accent,
                foregroundColor: AppPalette.of(context).onAccent,
                minimumSize: const Size.fromHeight(50),
                textStyle: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (entry.type == EntryType.program) ...[
              const SizedBox(height: 9),
              Text(
                'Confirm eligibility, fees and deadlines with the university.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppPalette.of(context).muted,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.title,
    required this.value,
  });
  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppPalette.of(context).card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.of(context).line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppPalette.of(context).ink, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppPalette.of(context).muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppPalette.of(context).ink,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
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
