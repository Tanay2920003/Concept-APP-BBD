import 'package:flutter/material.dart';

import '../data/app_preferences.dart';
import '../ui/app_ui.dart';

/// Shown once, on first launch.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.onStart});
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return AnnotatedRegion(
      value: overlayStyle(lightIcons: p.isDark),
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 40),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(40),
                          child: Image.asset(
                            'assets/images/campus_hero.png',
                            fit: BoxFit.cover,
                            alignment: const Alignment(-.25, 0),
                            cacheHeight: 1100,
                            semanticLabel:
                                'Students walking along a shaded campus path',
                          ),
                        ),
                      ),
                      Positioned(
                        left: 20,
                        bottom: 0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: p.cream,
                              width: 7,
                              strokeAlign: BorderSide.strokeAlignOutside,
                            ),
                          ),
                          child: const MoodFace(size: 88),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Hey! Let’s sort your campus day.',
                  style: text.headlineLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  'Know where to be next, stay above 75% attendance and never '
                  'lose track of what’s due.',
                  style: text.bodyLarge!.copyWith(color: p.muted, fontSize: 16),
                ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: onStart,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 58),
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: const Text('Let’s go'),
                ),
                const SizedBox(height: 14),
                Text(
                  'Independent demo with a fictional student. '
                  'Not affiliated with BBDU.',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
