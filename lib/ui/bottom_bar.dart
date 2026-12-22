import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/app_preferences.dart';

/// Four tabs with To-do raised in the centre, and a More button that opens a
/// pop-up instead of switching page.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.selectedIndex,
    required this.openTasks,
    required this.onSelected,
    required this.onMore,
  });

  final int selectedIndex;
  final int openTasks;
  final ValueChanged<int> onSelected;
  final VoidCallback onMore;

  static const _barHeight = 68.0;
  static const _rise = 20.0;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    Widget svg(String name, Color color) => SvgPicture.asset(
      'assets/icons/nav-$name.svg',
      width: 23,
      height: 23,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
    Widget tab(int index, String label, String asset) => _BarItem(
      label: label,
      selected: selectedIndex == index,
      onTap: () => onSelected(index),
      icon: (color) => svg(asset, color),
    );
    // Content fades out behind the bar instead of showing below it.
    return Container(
      padding: EdgeInsets.fromLTRB(
        14,
        4,
        14,
        12 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.cream.withValues(alpha: 0), p.cream],
          stops: const [.1, .75],
        ),
      ),
      child: SizedBox(
        height: _barHeight + _rise,
        child: Stack(
          children: [
            Positioned.fill(
              top: _rise,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: p.line),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: p.isDark ? .4 : .1),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: tab(0, 'Home', 'home')),
                  Expanded(child: tab(1, 'Campus', 'campus')),
                  Expanded(
                    child: _TodoButton(
                      selected: selectedIndex == 2,
                      openTasks: openTasks,
                      onTap: () => onSelected(2),
                    ),
                  ),
                  Expanded(child: tab(3, 'Student', 'student')),
                  Expanded(
                    child: _BarItem(
                      label: 'More',
                      selected: false,
                      onTap: onMore,
                      icon: (color) =>
                          Icon(Icons.apps_rounded, color: color, size: 25),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget Function(Color color) icon;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final color = selected ? p.ink : p.muted;
    return Semantics(
      button: true,
      selected: selected,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: SizedBox(
          height: AppBottomBar._barHeight,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    width: 52,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? p.tints.first
                          : p.tints.first.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: icon(color),
                  ),
                  const SizedBox(height: 3),
                  _BarLabel(label, color: color, selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BarLabel extends StatelessWidget {
  const _BarLabel(this.label, {required this.color, required this.selected});
  final String label;
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      label,
      style: TextStyle(
        color: color,
        fontSize: 12,
        height: 1.2,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
      ),
    ),
  );
}

class _TodoButton extends StatelessWidget {
  const _TodoButton({
    required this.selected,
    required this.openTasks,
    required this.onTap,
  });

  final bool selected;
  final int openTasks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: 'To-do, $openTasks open',
      excludeSemantics: true,
      onTap: onTap,
      child: Tooltip(
        message: 'To-do',
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Column(
            children: [
              Badge(
                isLabelVisible: openTasks > 0,
                label: Text('$openTasks'),
                backgroundColor: p.hero,
                textColor: Colors.white,
                offset: const Offset(-2, 2),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: p.accent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? p.ink : p.cream,
                      width: selected ? 3 : 4,
                    ),
                  ),
                  child: Icon(
                    Icons.checklist_rounded,
                    color: p.onAccent,
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: _BarLabel(
                    'To-do',
                    color: selected ? p.ink : p.muted,
                    selected: selected,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

typedef MoreItem = (IconData icon, String label, VoidCallback open);

/// Pops up above the More button and returns the chosen item's action.
Future<VoidCallback?> showMoreMenu(BuildContext context, List<MoreItem> items) {
  final p = AppPalette.of(context);
  return showGeneralDialog<VoidCallback>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close menu',
    barrierColor: Colors.black.withValues(alpha: .3),
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220),
    transitionBuilder: (_, animation, _, child) => ScaleTransition(
      alignment: const Alignment(.8, .86),
      scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
      child: FadeTransition(opacity: animation, child: child),
    ),
    pageBuilder: (context, _, _) => Align(
      alignment: Alignment.bottomRight,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          0,
          18,
          92 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Material(
          color: p.card,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: 250,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                for (final (index, (icon, label, open)) in items.indexed)
                  InkWell(
                    onTap: () => Navigator.pop(context, open),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: p.tints[index + 1],
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(icon, color: p.ink, size: 23),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              label,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
