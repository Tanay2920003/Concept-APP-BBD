import 'package:flutter/material.dart';

import '../data/app_preferences.dart';
import '../data/bbdu_data.dart';
import '../ui/entry_cards.dart';

class BbduSearchDelegate extends SearchDelegate<AppEntry?> {
  BbduSearchDelegate({
    required this.entries,
    required this.savedIds,
    required this.onToggleSaved,
  });
  final List<AppEntry> entries;
  final Set<String> savedIds;
  final ValueChanged<AppEntry> onToggleSaved;

  List<AppEntry> get _matches {
    final value = query.trim().toLowerCase();
    if (value.isEmpty) return entries.take(10).toList();
    return entries
        .where((entry) => entry.searchable.contains(value))
        .take(50)
        .toList();
  }

  @override
  String get searchFieldLabel => 'Search courses, places, notices';

  @override
  ThemeData appBarTheme(BuildContext context) => Theme.of(context).copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: AppPalette.of(context).cream,
      foregroundColor: AppPalette.of(context).ink,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      hintStyle: TextStyle(color: AppPalette.of(context).muted),
    ),
  );

  @override
  List<Widget> buildActions(BuildContext context) => [
    if (query.isNotEmpty)
      IconButton(onPressed: () => query = '', icon: Icon(Icons.clear_rounded)),
  ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
    onPressed: () => close(context, null),
    icon: Icon(Icons.arrow_back_rounded),
  );

  @override
  Widget buildResults(BuildContext context) => _buildMatches(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildMatches(context);

  Widget _buildMatches(BuildContext context) {
    final results = _matches;
    if (results.isEmpty)
      return const EmptyState(
        title: 'No results',
        body: 'Try another program, place, club or service.',
      );
    return StatefulBuilder(
      builder: (context, setState) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          if (query.isEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'Suggestions',
                style: TextStyle(
                  color: AppPalette.of(context).muted,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ...results.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GenericEntryCard(
                entry: entry,
                isSaved: savedIds.contains(entry.id),
                onOpen: () => close(context, entry),
                onSave: () {
                  onToggleSaved(entry);
                  setState(() {});
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
