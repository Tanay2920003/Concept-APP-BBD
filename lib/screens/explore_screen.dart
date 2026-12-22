import 'package:flutter/material.dart';

import '../data/app_preferences.dart';
import '../data/bbdu_data.dart';
import '../ui/entry_cards.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({
    super.key,
    required this.onOpen,
    required this.onToggleSaved,
    required this.savedIds,
    required this.palette,
    required this.prefs,
  });
  final ValueChanged<AppEntry> onOpen;
  final ValueChanged<AppEntry> onToggleSaved;
  final Set<String> savedIds;
  final AppPalette palette;
  final AppPreferences prefs;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _search = TextEditingController();
  String _level = 'All';
  String _school = 'All schools';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final compact = widget.prefs.compactCards;
    final query = _search.text.trim().toLowerCase();
    final visible = programs.where((program) {
      final matchesLevel = _level == 'All' || program.level == _level;
      final matchesSchool =
          _school == 'All schools' || program.category == _school;
      final matchesQuery = query.isEmpty || program.searchable.contains(query);
      return matchesLevel && matchesSchool && matchesQuery;
    }).toList();

    return ListView(
      padding: EdgeInsets.fromLTRB(18, 14, 18, 120),
      children: [
        Text(
          'Courses',
          style: TextStyle(
            color: palette.ink,
            fontSize: 28,
            height: 1.08,
            fontWeight: FontWeight.w800,
            letterSpacing: -.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Programs from BBDU’s public course catalogue.',
          style: TextStyle(color: palette.muted, fontSize: 14.5),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Search programs or subjects',
          ),
        ),
        const SizedBox(height: 13),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: ['All', 'UG', 'PG', 'PhD'].map((level) {
              final selected = _level == level;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(
                    level == 'All'
                        ? 'All levels'
                        : level == 'UG'
                        ? 'Undergraduate'
                        : level == 'PG'
                        ? 'Postgraduate'
                        : 'Doctoral',
                  ),
                  selected: selected,
                  onSelected: (_) => setState(() => _level = level),
                  selectedColor: palette.accent,
                  backgroundColor: palette.card,
                  side: BorderSide(
                    color: selected ? palette.accent : palette.line,
                  ),
                  labelStyle: TextStyle(
                    color: selected ? palette.onAccent : palette.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: palette.card,
            border: Border.all(color: palette.line),
            borderRadius: BorderRadius.circular(16),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _school,
              dropdownColor: palette.card,
              borderRadius: BorderRadius.circular(16),
              icon: Icon(Icons.expand_more_rounded, color: palette.ink),
              style: TextStyle(
                color: palette.ink,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
              items: <String>['All schools', ...schools, 'Research']
                  .map(
                    (school) => DropdownMenuItem(
                      value: school,
                      child: Text(
                        school,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: palette.ink, fontSize: 14.5),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (school) =>
                  setState(() => _school = school ?? 'All schools'),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: palette.lilac,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '${visible.length} programs',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: palette.ink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (visible.isEmpty)
          const EmptyState(
            title: 'No programs found',
            body: 'Try a different subject or school filter.',
          )
        else
          ...visible.map(
            (entry) => Padding(
              padding: EdgeInsets.only(bottom: compact ? 8 : 11),
              child: ProgramCard(
                entry: entry,
                isSaved: widget.savedIds.contains(entry.id),
                onOpen: () => widget.onOpen(entry),
                onSave: () => widget.onToggleSaved(entry),
                palette: palette,
                compact: compact,
              ),
            ),
          ),
        const SizedBox(height: 6),
        Text(
          'Taken from the public course pages. Confirm eligibility, duration and fees with the university.',
          style: TextStyle(color: palette.muted, fontSize: 12.5, height: 1.4),
        ),
      ],
    );
  }
}
