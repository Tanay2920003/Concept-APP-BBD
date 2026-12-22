import 'package:flutter/material.dart';

import '../data/app_preferences.dart';
import '../data/bbdu_data.dart';
import '../ui/entry_cards.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({
    super.key,
    required this.savedIds,
    required this.allAvailableEntries,
    required this.onToggleSaved,
    required this.onOpen,
  });
  final Set<String> savedIds;
  final List<AppEntry> allAvailableEntries;
  final ValueChanged<AppEntry> onToggleSaved;
  final ValueChanged<AppEntry> onOpen;

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  late Set<String> _savedIds;

  @override
  void initState() {
    super.initState();
    _savedIds = widget.savedIds.toSet();
  }

  void _toggleSaved(AppEntry entry) {
    setState(() => _savedIds.remove(entry.id));
    widget.onToggleSaved(entry);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final entries = widget.allAvailableEntries
        .where((entry) => _savedIds.contains(entry.id))
        .toSet()
        .toList();
    return Scaffold(
      backgroundColor: p.cream,
      appBar: AppBar(
        title: Text(
          'Saved items',
          style: TextStyle(color: p.ink, fontWeight: FontWeight.w800),
        ),
        backgroundColor: p.cream,
        foregroundColor: p.ink,
        surfaceTintColor: Colors.transparent,
      ),
      body: entries.isEmpty
          ? const EmptyState(
              title: 'Nothing saved yet',
              body: 'Bookmark a program, notice, campus place or service to keep it close.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              children: entries
                  .map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GenericEntryCard(
                        entry: entry,
                        isSaved: true,
                        onOpen: () => widget.onOpen(entry),
                        onSave: () => _toggleSaved(entry),
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}
