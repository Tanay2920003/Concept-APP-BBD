import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_preferences.dart';

ThemeData buildAppTheme(Brightness brightness, AppAccent accent) {
  final p = AppPalette.from(brightness, accent);
  TextStyle display(double size) => TextStyle(
    fontSize: size,
    height: 1.18,
    fontWeight: FontWeight.w800,
    letterSpacing: -.6,
    color: p.ink,
  );
  const buttonText = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);
  const buttonShape = StadiumBorder();
  OutlineInputBorder field(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    extensions: [p],
    scaffoldBackgroundColor: p.cream,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F6A5F),
          brightness: brightness,
        ).copyWith(
          primary: p.isDark ? p.accent : p.hero,
          onPrimary: p.isDark ? p.onAccent : Colors.white,
          secondary: p.accent,
          onSecondary: p.onAccent,
          secondaryContainer: p.accent,
          onSecondaryContainer: p.onAccent,
          surface: p.paper,
          onSurface: p.ink,
          onSurfaceVariant: p.muted,
          outline: p.line,
          error: p.alert,
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.cream,
      foregroundColor: p.ink,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: display(20),
      systemOverlayStyle: overlayStyle(lightIcons: p.isDark),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: p.line,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        minimumSize: const Size(0, 50),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.ink,
        side: BorderSide(color: p.line, width: 1.2),
        minimumSize: const Size(0, 48),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.isDark ? p.accent : p.hero,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.accent : p.card,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.onAccent : p.ink,
        ),
        side: WidgetStatePropertyAll(BorderSide(color: p.line)),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.card,
      selectedColor: p.accent,
      side: BorderSide(color: p.line),
      shape: const StadiumBorder(),
      showCheckmark: false,
      labelStyle: TextStyle(
        fontSize: 13.5,
        color: p.ink,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: TextStyle(
        fontSize: 13.5,
        color: p.onAccent,
        fontWeight: FontWeight.w700,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: p.ink,
      unselectedLabelColor: p.muted,
      indicatorColor: p.accent,
      dividerColor: p.line,
      labelStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
      unselectedLabelStyle: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
      ),
    ),
    textTheme: TextTheme(
      headlineLarge: display(30),
      headlineMedium: display(24),
      titleLarge: display(20),
      titleMedium: TextStyle(
        fontSize: 15.5,
        height: 1.3,
        fontWeight: FontWeight.w700,
        color: p.ink,
      ),
      bodyLarge: TextStyle(fontSize: 15.5, height: 1.45, color: p.ink),
      bodyMedium: TextStyle(fontSize: 14, height: 1.4, color: p.muted),
      bodySmall: TextStyle(fontSize: 12.5, height: 1.4, color: p.muted),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      hintStyle: TextStyle(color: p.muted, fontSize: 15),
      labelStyle: TextStyle(color: p.muted, fontSize: 15),
      prefixIconColor: p.muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: field(p.line),
      enabledBorder: field(p.line),
      focusedBorder: field(p.isDark ? p.accent : p.hero, 1.6),
      errorBorder: field(p.alert),
      focusedErrorBorder: field(p.alert, 1.6),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.heroDeep,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      actionTextColor: p.accent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
}

SystemUiOverlayStyle overlayStyle({required bool lightIcons}) =>
    (lightIcons ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
        .copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
        );

/// A little face that shares the student's mood: 1 beams, 0 is calm, -1 worries.
class MoodFace extends StatelessWidget {
  const MoodFace({super.key, this.mood = 1, this.size = 56});

  final double mood;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: mood),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 450),
      curve: Curves.easeOutBack,
      builder: (_, value, _) => CustomPaint(
        size: Size.square(size),
        painter: _MoodFacePainter(value),
      ),
    ),
  );
}

class _MoodFacePainter extends CustomPainter {
  const _MoodFacePainter(this.mood);
  final double mood;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    const ink = Color(0xFF1B2B2A);
    canvas.drawCircle(
      Offset(s / 2, s / 2),
      s / 2,
      Paint()..color = const Color(0xFFFFCB45),
    );
    final cheek = Paint()..color = const Color(0xFFFF8B73);
    final eye = Paint()..color = ink;
    for (final side in [-1, 1]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(s * (.5 + side * .16), s * .42),
          width: s * .09,
          height: s * .14,
        ),
        eye,
      );
      canvas.drawCircle(Offset(s * (.5 + side * .3), s * .57), s * .06, cheek);
    }
    final y = s * (.64 - mood * .03);
    canvas.drawPath(
      Path()
        ..moveTo(s * .37, y)
        ..quadraticBezierTo(s * .5, y + s * .2 * mood, s * .63, y),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .055
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_MoodFacePainter oldDelegate) => oldDelegate.mood != mood;
}

/// One colour per subject, the same everywhere it appears. A lab shares its
/// subject's colour. Decorative: never the only carrier of meaning.
Color subjectColor(String title) =>
    switch (title.replaceFirst(RegExp(r' Lab$'), '')) {
      'Data Structures' => const Color(0xFFFF8B73),
      'Database Systems' => const Color(0xFF55A9F0),
      'Discrete Mathematics' => const Color(0xFFF2B51D),
      'Computer Networks' => const Color(0xFF35B98A),
      'Operating Systems' => const Color(0xFFE678A8),
      _ => const Color(0xFF9A8CE8),
    };

/// Deep teal surface for identity and page headers. Always carries white text.
class HeroPanel extends StatelessWidget {
  const HeroPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppPalette.of(context).hero,
    borderRadius: BorderRadius.circular(28),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// Plain content surface.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: color ?? p.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: color == null ? BorderSide(color: p.line) : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 48),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
        ),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ],
    ),
  );
}

/// Marks fictional records. Hidden when the user turns sample labels off.
class SamplePill extends StatelessWidget {
  const SamplePill({super.key, this.label = 'Sample data', this.onHero = true});
  final String label;

  /// Whether it sits on a [HeroPanel] rather than the page.
  final bool onHero;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: onHero
          ? Colors.white.withValues(alpha: .16)
          : AppPalette.of(context).lilac,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: onHero ? Colors.white : AppPalette.of(context).ink,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class StudentAvatar extends StatelessWidget {
  const StudentAvatar({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(shape: BoxShape.circle, color: p.accent),
      child: ClipOval(
        child: Image.asset(
          'assets/images/student-demo-avatar.png',
          fit: BoxFit.cover,
          cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}

/// Attendance bar with a tick at the 75% target.
class AttendanceBar extends StatelessWidget {
  const AttendanceBar({
    super.key,
    required this.percent,
    this.target = 75,
    this.height = 8,
    this.track,
  });

  final Color? track;

  final double percent;
  final double target;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return SizedBox(
      height: height + 6,
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          alignment: Alignment.centerLeft,
          children: [
            Container(
              height: height,
              decoration: BoxDecoration(
                color: track ?? p.lilac,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              height: height,
              width: box.maxWidth * (percent / 100).clamp(0, 1),
              decoration: BoxDecoration(
                color: percent >= target ? p.good : p.alert,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Positioned(
              left: box.maxWidth * target / 100 - 1,
              top: 0,
              bottom: 0,
              child: Container(width: 2, color: p.ink),
            ),
          ],
        ),
      ),
    );
  }
}
