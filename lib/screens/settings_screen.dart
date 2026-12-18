import 'package:flutter/material.dart';

const _ink = Color(0xFF183D35);
const _cream = Color(0xFFF7F5EF);
const _muted = Color(0xFF65756B);
const _line = Color(0xFFD9DFD4);
const _lime = Color(0xFFC4E66B);

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.savedCount,
    required this.onClearSaved,
    required this.onResetStudentTools,
  });

  final int savedCount;
  final VoidCallback onClearSaved;
  final VoidCallback onResetStudentTools;

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String action,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: _cream,
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _clearSaved(BuildContext context) async {
    if (savedCount == 0) return;
    final confirmed = await _confirm(
      context,
      title: 'Clear saved items?',
      message: 'This removes $savedCount bookmarks stored on this device.',
      action: 'Clear items',
    );
    if (!confirmed || !context.mounted) return;
    onClearSaved();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved items cleared from this device.')),
    );
  }

  Future<void> _resetStudentTools(BuildContext context) async {
    final confirmed = await _confirm(
      context,
      title: 'Reset student tools?',
      message:
          'This clears planner tasks and restores the sample attendance tracker. Your saved bookmarks and sample fee records stay as they are.',
      action: 'Reset tools',
    );
    if (!confirmed || !context.mounted) return;
    onResetStudentTools();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Planner and sample attendance reset.')),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _cream,
    appBar: AppBar(
      backgroundColor: _cream,
      foregroundColor: _ink,
      title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _ink,
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your campus, your device',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'serif',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Manage the demo data saved by this concept. No student account is connected.',
                style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.45),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const _SettingsHeading('On this device'),
        const SizedBox(height: 8),
        _SettingsCard(
          children: [
            _SettingsRow(
              icon: Icons.bookmarks_outlined,
              title: 'Saved items',
              detail: '$savedCount bookmarks stored locally',
              trailing: TextButton(
                onPressed: savedCount == 0 ? null : () => _clearSaved(context),
                child: const Text('Clear'),
              ),
            ),
            const Divider(height: 1, color: _line),
            _SettingsRow(
              icon: Icons.checklist_rounded,
              title: 'Planner & attendance',
              detail: 'Tasks and tracker changes stay on this device',
              trailing: TextButton(
                onPressed: () => _resetStudentTools(context),
                child: const Text('Reset'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 21),
        const _SettingsHeading('Privacy'),
        const SizedBox(height: 8),
        const _SettingsCard(
          children: [
            _SettingsRow(
              icon: Icons.person_off_outlined,
              title: 'Fictional student records',
              detail: 'Profile, fees, receipts, grades and attendance are examples. No university login or payment is connected.',
            ),
            Divider(height: 1, color: _line),
            _SettingsRow(
              icon: Icons.phonelink_lock_outlined,
              title: 'Local student tools',
              detail: 'Bookmarks, planner tasks and attendance are saved in this app installation.',
            ),
            Divider(height: 1, color: _line),
            _SettingsRow(
              icon: Icons.wifi_rounded,
              title: 'In-app updates',
              detail: 'Public notices and map tiles may use the internet. They display in the app and do not open an external browser.',
            ),
          ],
        ),
        const SizedBox(height: 21),
        const _SettingsHeading('About this concept'),
        const SizedBox(height: 8),
        _SettingsCard(
          children: const [
            _SettingsRow(
              icon: Icons.school_outlined,
              title: 'BBDU Campus Concept',
              detail: 'Independent student companion concept · version 1.0.0',
            ),
            Divider(height: 1, color: _line),
            _SettingsRow(
              icon: Icons.info_outline_rounded,
              title: 'Not an official university app',
              detail: 'This project is not affiliated with, approved by or maintained by BBDU.',
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Center(
          child: Text(
            'Made as a free-to-use, independent concept.',
            style: TextStyle(color: _muted, fontSize: 10),
          ),
        ),
      ],
    ),
  );
}

class _SettingsHeading extends StatelessWidget {
  const _SettingsHeading(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      color: _ink,
      fontSize: 16,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _line),
    ),
    child: Column(children: children),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.detail,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String detail;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFE9EEE8),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: _ink, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(detail, style: const TextStyle(color: _muted, fontSize: 10, height: 1.4)),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 4), trailing!],
      ],
    ),
  );
}
