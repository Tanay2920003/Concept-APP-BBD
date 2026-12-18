import 'package:flutter/material.dart';

import '../data/app_preferences.dart';
import '../data/demo_student.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.preferences,
    required this.onPreferencesChanged,
    required this.savedCount,
    required this.onOpenSaved,
    required this.onOpenStudentCenter,
    required this.onClearSaved,
    required this.onResetStudentTools,
    this.embedded = false,
  });

  final AppPreferences preferences;
  final ValueChanged<AppPreferences> onPreferencesChanged;
  final int savedCount;
  final VoidCallback onOpenSaved;
  final VoidCallback onOpenStudentCenter;
  final VoidCallback onClearSaved;
  final VoidCallback onResetStudentTools;
  final bool embedded;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppPreferences _prefs;

  @override
  void initState() {
    super.initState();
    _prefs = widget.preferences;
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preferences != widget.preferences) {
      _prefs = widget.preferences;
    }
  }

  void _update(AppPreferences next) {
    setState(() => _prefs = next);
    widget.onPreferencesChanged(next);
  }

  static const _tabLabels = <String>[
    'Home',
    'Academics',
    'Campus',
    'Student',
    'Settings',
  ];

  Future<bool> _confirm(
    BuildContext context,
    AppPalette palette, {
    required String title,
    required String message,
    required String action,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: palette.line),
            ),
            title: Text(
              title,
              style: TextStyle(
                color: palette.ink,
                fontFamily: 'serif',
                fontWeight: FontWeight.w700,
              ),
            ),
            content: Text(
              message,
              style: TextStyle(color: palette.muted, height: 1.45),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Cancel', style: TextStyle(color: palette.muted)),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: palette.onAccent,
                ),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _clearSaved(BuildContext context, AppPalette palette) async {
    if (widget.savedCount == 0) return;
    final confirmed = await _confirm(
      context,
      palette,
      title: 'Clear saved items?',
      message:
          'This removes ${widget.savedCount} bookmarks stored on this device.',
      action: 'Clear items',
    );
    if (!confirmed || !context.mounted) return;
    widget.onClearSaved();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved items cleared from this device.')),
    );
  }

  Future<void> _resetStudentTools(
    BuildContext context,
    AppPalette palette,
  ) async {
    final confirmed = await _confirm(
      context,
      palette,
      title: 'Reset student tools?',
      message:
          'This clears planner tasks and restores the sample attendance tracker. Your saved bookmarks and preferences stay as they are.',
      action: 'Reset tools',
    );
    if (!confirmed || !context.mounted) return;
    widget.onResetStudentTools();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Planner and sample attendance reset.')),
    );
  }

  Future<void> _resetPreferences(
    BuildContext context,
    AppPalette palette,
  ) async {
    final confirmed = await _confirm(
      context,
      palette,
      title: 'Restore default settings?',
      message:
          'Resets theme, accent color, layout density, and feed preferences to their defaults.',
      action: 'Restore defaults',
    );
    if (!confirmed || !context.mounted) return;
    _update(const AppPreferences());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Preferences restored to defaults.')),
    );
  }

  void _pickDefaultTab(BuildContext context, AppPalette palette) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Default start tab',
                style: TextStyle(
                  color: palette.ink,
                  fontFamily: 'serif',
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose which tab opens first when you launch the app.',
                style: TextStyle(color: palette.muted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              ...List.generate(_tabLabels.length, (index) {
                final selected = _prefs.defaultTab == index;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: selected ? palette.lilac : palette.paper,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        _update(_prefs.copyWith(defaultTab: index));
                        Navigator.pop(context);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              switch (index) {
                                0 => Icons.home_rounded,
                                1 => Icons.explore_rounded,
                                2 => Icons.map_outlined,
                                3 => Icons.school_outlined,
                                _ => Icons.settings_outlined,
                              },
                              color: palette.ink,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _tabLabels[index],
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 14,
                                  fontWeight: selected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                            if (selected)
                              Icon(
                                Icons.check_circle_rounded,
                                color: palette.plum,
                                size: 20,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showInfoSheet(
    BuildContext context,
    AppPalette palette, {
    required String title,
    required String subtitle,
    required List<({IconData icon, String heading, String body})> items,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: palette.ink,
                  fontFamily: 'serif',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(color: palette.muted, fontSize: 12),
              ),
              const SizedBox(height: 16),
              ...items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: palette.lilac,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(item.icon, color: palette.ink, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.heading,
                              style: TextStyle(
                                color: palette.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.body,
                              style: TextStyle(
                                color: palette.muted,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.from(
      Theme.of(context).brightness,
      _prefs.accent,
    );

    return Scaffold(
      backgroundColor: palette.cream,
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        backgroundColor: palette.cream,
        foregroundColor: palette.ink,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Settings',
          style: TextStyle(
            color: palette.ink,
            fontFamily: 'serif',
            fontWeight: FontWeight.w700,
            fontSize: widget.embedded ? 27 : 23,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          18,
          6,
          18,
          widget.embedded ? 104 : 32,
        ),
        children: [
          _ProfileHeroCard(
            palette: palette,
            showSampleBadge: _prefs.showSampleBadges,
            onTap: () {
              if (!widget.embedded) Navigator.pop(context);
              widget.onOpenStudentCenter();
            },
          ),
          const SizedBox(height: 22),
          _SettingsHeading('Appearance', palette: palette),
          const SizedBox(height: 8),
          _SettingsCard(
            palette: palette,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _IconBadge(
                          icon: Icons.brightness_6_outlined,
                          palette: palette,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Theme mode',
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Switch between light chalk and dark botanical',
                                style: TextStyle(
                                  color: palette.muted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<AppThemePreference>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: AppThemePreference.light,
                          label: Text('Light'),
                          icon: Icon(Icons.light_mode_outlined, size: 16),
                        ),
                        ButtonSegment(
                          value: AppThemePreference.dark,
                          label: Text('Dark'),
                          icon: Icon(Icons.dark_mode_outlined, size: 16),
                        ),
                        ButtonSegment(
                          value: AppThemePreference.system,
                          label: Text('Auto'),
                          icon: Icon(Icons.contrast_rounded, size: 16),
                        ),
                      ],
                      selected: <AppThemePreference>{_prefs.themePreference},
                      onSelectionChanged: (selection) => _update(
                        _prefs.copyWith(themePreference: selection.first),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: palette.line),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _IconBadge(
                          icon: Icons.palette_outlined,
                          palette: palette,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Accent color',
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Active highlight: ${_prefs.accent.label}',
                                style: TextStyle(
                                  color: palette.muted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: AppAccent.values.map((accent) {
                        final selected = _prefs.accent == accent;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () =>
                                  _update(_prefs.copyWith(accent: accent)),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? palette.lilac
                                      : palette.paper,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selected
                                        ? palette.ink
                                        : palette.line,
                                    width: selected ? 1.4 : 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: accent.color,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.black12,
                                        ),
                                      ),
                                      child: selected
                                          ? Icon(
                                              Icons.check_rounded,
                                              size: 15,
                                              color: accent.onColor,
                                            )
                                          : null,
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      accent.label,
                                      style: TextStyle(
                                        color: palette.ink,
                                        fontSize: 10,
                                        fontWeight: selected
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: palette.line),
              _SettingsSwitchRow(
                palette: palette,
                icon: Icons.view_agenda_outlined,
                title: 'Compact feed cards',
                detail: 'Tighter padding on Home and Student Hub lists',
                value: _prefs.compactCards,
                onChanged: (v) => _update(_prefs.copyWith(compactCards: v)),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _SettingsHeading('Campus & Flow', palette: palette),
          const SizedBox(height: 8),
          _SettingsCard(
            palette: palette,
            children: [
              _SettingsRow(
                palette: palette,
                icon: Icons.launch_rounded,
                title: 'Default start tab',
                detail: 'Opens on ${_tabLabels[_prefs.defaultTab]}',
                onTap: () => _pickDefaultTab(context, palette),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: palette.muted,
                  size: 20,
                ),
              ),
              Divider(height: 1, color: palette.line),
              _SettingsSwitchRow(
                palette: palette,
                icon: Icons.campaign_outlined,
                title: 'Auto-refresh notices',
                detail: 'Fetch public BBDU updates on startup',
                value: _prefs.autoRefreshNotices,
                onChanged: (v) =>
                    _update(_prefs.copyWith(autoRefreshNotices: v)),
              ),
              Divider(height: 1, color: palette.line),
              _SettingsSwitchRow(
                palette: palette,
                icon: Icons.schedule_rounded,
                title: 'Today’s classes & fee card',
                detail: 'Show class & balance snapshot on Home',
                value: _prefs.showClassReminders,
                onChanged: (v) =>
                    _update(_prefs.copyWith(showClassReminders: v)),
              ),
              Divider(height: 1, color: palette.line),
              _SettingsSwitchRow(
                palette: palette,
                icon: Icons.threed_rotation_rounded,
                title: '3D campus map',
                detail: 'Open interactive map in tilted 3D perspective',
                value: _prefs.map3dDefault,
                onChanged: (v) => _update(_prefs.copyWith(map3dDefault: v)),
              ),
              Divider(height: 1, color: palette.line),
              _SettingsSwitchRow(
                palette: palette,
                icon: Icons.label_outline_rounded,
                title: 'Sample data badges',
                detail: 'Show DEMO / SAMPLE indicators on fictional data',
                value: _prefs.showSampleBadges,
                onChanged: (v) => _update(_prefs.copyWith(showSampleBadges: v)),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _SettingsHeading('On this device', palette: palette),
          const SizedBox(height: 8),
          _SettingsCard(
            palette: palette,
            children: [
              _SettingsRow(
                palette: palette,
                icon: Icons.bookmarks_outlined,
                title: 'Saved items',
                detail: '${widget.savedCount} bookmarks stored locally',
                onTap: () {
                  if (!widget.embedded) Navigator.pop(context);
                  widget.onOpenSaved();
                },
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: widget.savedCount == 0
                          ? null
                          : () => _clearSaved(context, palette),
                      child: const Text('Clear'),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: palette.line),
              _SettingsRow(
                palette: palette,
                icon: Icons.checklist_rounded,
                title: 'Planner & attendance',
                detail: 'Tasks and tracker changes stay on this device',
                trailing: TextButton(
                  onPressed: () => _resetStudentTools(context, palette),
                  child: const Text('Reset'),
                ),
              ),
              Divider(height: 1, color: palette.line),
              _SettingsRow(
                palette: palette,
                icon: Icons.tune_rounded,
                title: 'App preferences',
                detail: 'Restore default theme, accent, and toggles',
                trailing: TextButton(
                  onPressed: () => _resetPreferences(context, palette),
                  child: const Text('Defaults'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _SettingsHeading('Privacy & About', palette: palette),
          const SizedBox(height: 8),
          _SettingsCard(
            palette: palette,
            children: [
              _SettingsRow(
                palette: palette,
                icon: Icons.phonelink_lock_outlined,
                title: 'Privacy & local storage',
                detail: 'Fictional student records · no university login',
                onTap: () => _showInfoSheet(
                  context,
                  palette,
                  title: 'Privacy & local storage',
                  subtitle: 'How this concept handles data on your device',
                  items: const [
                    (
                      icon: Icons.person_off_outlined,
                      heading: 'Fictional student records',
                      body:
                          'Profile, fees, receipts, grades and attendance are examples. No university login or payment is connected.',
                    ),
                    (
                      icon: Icons.storage_rounded,
                      heading: 'Stored only on this device',
                      body:
                          'Bookmarks, planner tasks and attendance stay inside this app installation.',
                    ),
                    (
                      icon: Icons.wifi_rounded,
                      heading: 'Public in-app updates',
                      body:
                          'Public notices and map tiles may use the internet and render inside the app.',
                    ),
                  ],
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: palette.muted,
                  size: 20,
                ),
              ),
              Divider(height: 1, color: palette.line),
              _SettingsRow(
                palette: palette,
                icon: Icons.school_outlined,
                title: 'About BBDU Campus Concept',
                detail: 'Independent companion concept · v1.0.0',
                onTap: () => _showInfoSheet(
                  context,
                  palette,
                  title: 'BBDU Campus Concept',
                  subtitle: 'Version 1.0.0 · Independent student companion',
                  items: const [
                    (
                      icon: Icons.info_outline_rounded,
                      heading: 'Not an official university app',
                      body:
                          'This project is not affiliated with, approved by or maintained by Babu Banarasi Das University.',
                    ),
                    (
                      icon: Icons.auto_awesome_outlined,
                      heading: 'Designed for daily campus flow',
                      body:
                          'Combines public academic catalogs, live notice snapshots, an interactive 3D campus map, and a demo student space.',
                    ),
                  ],
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: palette.muted,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              'Made as a free-to-use, independent concept.',
              style: TextStyle(color: palette.muted, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeroCard extends StatelessWidget {
  const _ProfileHeroCard({
    required this.palette,
    required this.showSampleBadge,
    required this.onTap,
  });

  final AppPalette palette;
  final bool showSampleBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.plum, const Color(0xFF23574B)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: palette.isDark ? 0.35 : 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: palette.accent.withValues(alpha: 0.8),
                          width: 2,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        'assets/images/student-demo-avatar.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Center(
                          child: Text(
                            'AS',
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'serif',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            demoStudent.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'serif',
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${demoStudent.program} · ${demoStudent.semester}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white70,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (showSampleBadge)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          'DEMO PROFILE',
                          style: TextStyle(
                            color: palette.onAccent,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    if (showSampleBadge) const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Tap to open Student Space & records',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsHeading extends StatelessWidget {
  const _SettingsHeading(this.label, {required this.palette});
  final String label;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4),
    child: Text(
      label,
      style: TextStyle(
        color: palette.ink,
        fontFamily: 'serif',
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children, required this.palette});
  final List<Widget> children;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: palette.card,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: palette.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(children: children),
  );
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon, required this.palette});
  final IconData icon;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      color: palette.lilac,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(icon, color: palette.ink, size: 18),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.palette,
    required this.icon,
    required this.title,
    required this.detail,
    this.trailing,
    this.onTap,
  });

  final AppPalette palette;
  final IconData icon;
  final String title;
  final String detail;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          _IconBadge(icon: icon, palette: palette),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    ),
  );
}

class _SettingsSwitchRow extends StatelessWidget {
  const _SettingsSwitchRow({
    required this.palette,
    required this.icon,
    required this.title,
    required this.detail,
    required this.value,
    required this.onChanged,
  });

  final AppPalette palette;
  final IconData icon;
  final String title;
  final String detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => onChanged(!value),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          _IconBadge(icon: icon, palette: palette),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: value,
            activeTrackColor: palette.accent,
            activeThumbColor: palette.onAccent,
            onChanged: onChanged,
          ),
        ],
      ),
    ),
  );
}
