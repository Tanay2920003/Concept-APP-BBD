import 'package:flutter/material.dart';

import '../data/app_preferences.dart';
import '../data/bbdu_data.dart';
import '../data/campus_locations.dart';

const _featuredId = 'place-stadium';

class CampusScreen extends StatefulWidget {
  const CampusScreen({
    super.key,
    required this.onOpen,
    required this.onToggleSaved,
    required this.savedIds,
    required this.onOpenMap,
    required this.onDirections,
    required this.palette,
    required this.prefs,
  });
  final ValueChanged<AppEntry> onOpen;
  final ValueChanged<AppEntry> onToggleSaved;
  final Set<String> savedIds;
  final VoidCallback onOpenMap;
  final VoidCallback onDirections;
  final AppPalette palette;
  final AppPreferences prefs;

  @override
  State<CampusScreen> createState() => _CampusScreenState();
}

class _CampusScreenState extends State<CampusScreen> {
  String _view = 'Places';
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final compact = widget.prefs.compactCards;
    final query = _search.text.toLowerCase().trim();
    final entries = (_view == 'Places' ? campusPlaces : clubs)
        .where((entry) => query.isEmpty || entry.searchable.contains(query))
        .toList();
    final listEntries = _view == 'Places'
        ? entries.where((entry) => entry.id != _featuredId).toList()
        : entries;
    return ListView(
      padding: EdgeInsets.fromLTRB(18, 14, 18, 120),
      children: [
        Text(
          'Campus guide',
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
          'Buildings, labs, facilities and student clubs.',
          style: TextStyle(color: palette.muted, fontSize: 14.5),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: _view == 'Places'
                ? 'Search buildings, labs, facilities'
                : 'Search student communities',
            suffixIcon: IconButton(
              tooltip: 'Open interactive campus map',
              onPressed: widget.onOpenMap,
              icon: Icon(Icons.map_outlined, color: palette.ink),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _CampusMapLauncher(
          onOpenMap: widget.onOpenMap,
          onDirections: widget.onDirections,
          onOpenFeatured: () => widget.onOpen(
            campusPlaces.firstWhere((entry) => entry.id == _featuredId),
          ),
          palette: palette,
        ),
        const SizedBox(height: 16),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: 'Places',
              label: Text('Places'),
              icon: Icon(Icons.place_outlined, size: 17),
            ),
            ButtonSegment(
              value: 'Clubs',
              label: Text('Clubs'),
              icon: Icon(Icons.groups_outlined, size: 17),
            ),
          ],
          selected: <String>{_view},
          onSelectionChanged: (selection) =>
              setState(() => _view = selection.first),
          style: ButtonStyle(
            visualDensity: VisualDensity.compact,
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return palette.accent;
              }
              return palette.card;
            }),
            foregroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return palette.onAccent;
              }
              return palette.ink;
            }),
            side: WidgetStatePropertyAll(BorderSide(color: palette.line)),
            textStyle: const WidgetStatePropertyAll(
              TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (listEntries.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _view == 'Places'
                        ? 'Explore campus'
                        : 'Find your community',
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: palette.lilac,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${listEntries.length}',
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ...listEntries.map(
          (entry) => Padding(
            padding: EdgeInsets.only(bottom: compact ? 8 : 10),
            child: _CompactCampusEntry(
              entry: entry,
              isSaved: widget.savedIds.contains(entry.id),
              onOpen: () => widget.onOpen(entry),
              onSave: () => widget.onToggleSaved(entry),
              palette: palette,
              compact: compact,
            ),
          ),
        ),
      ],
    );
  }
}

class _CompactCampusEntry extends StatelessWidget {
  const _CompactCampusEntry({
    required this.entry,
    required this.isSaved,
    required this.onOpen,
    required this.onSave,
    required this.palette,
    this.compact = false,
  });

  final AppEntry entry;
  final bool isSaved;
  final VoidCallback onOpen;
  final VoidCallback onSave;
  final AppPalette palette;
  final bool compact;

  @override
  Widget build(BuildContext context) => Material(
    color: palette.card,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: EdgeInsets.fromLTRB(
          12,
          compact ? 10 : 12,
          8,
          compact ? 10 : 12,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: palette.line),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: palette.tintFor(entry.title),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(entry.icon, color: palette.ink, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    entry.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: palette.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: isSaved ? 'Remove saved item' : 'Save item',
              visualDensity: VisualDensity.compact,
              onPressed: onSave,
              icon: Icon(
                isSaved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: isSaved ? palette.ink : palette.muted,
                size: 19,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CampusMapLauncher extends StatelessWidget {
  const _CampusMapLauncher({
    required this.onOpenMap,
    required this.onDirections,
    required this.onOpenFeatured,
    required this.palette,
  });
  final VoidCallback onOpenMap;
  final VoidCallback onDirections;
  final VoidCallback onOpenFeatured;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: palette.isDark ? 0.25 : 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
            child: Material(
              color: palette.lilac,
              child: InkWell(
                onTap: onOpenMap,
                child: SizedBox(
                  height: 204,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(
                        painter: _CampusPreviewPainter(palette: palette),
                      ),
                      Positioned(
                        left: 13,
                        top: 13,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: palette.card.withValues(alpha: .94),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: palette.line),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.explore_rounded,
                                color: palette.ink,
                                size: 14,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'BBD City',
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Positioned(
                        left: 28,
                        bottom: 40,
                        child: _MapDot(
                          color: Color(0xFF327EF0),
                          icon: Icons.my_location_rounded,
                        ),
                      ),
                      Positioned(
                        left: 182,
                        top: 68,
                        child: _MapDot(
                          color: palette.accent,
                          icon: Icons.stadium_rounded,
                          large: true,
                        ),
                      ),
                      Positioned(
                        right: 44,
                        top: 38,
                        child: _MapDot(
                          color: palette.hero,
                          icon: Icons.science_rounded,
                        ),
                      ),
                      Positioned(
                        right: 83,
                        bottom: 40,
                        child: _MapDot(
                          color: palette.hero,
                          icon: Icons.theater_comedy_rounded,
                        ),
                      ),
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: palette.card.withValues(alpha: .94),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: palette.line),
                          ),
                          child: Text(
                            '${campusMapPoints.length} pins',
                            style: TextStyle(
                              color: palette.ink,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
            child: Column(
              children: [
                InkWell(
                  onTap: onOpenFeatured,
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/campus_hero.png',
                          width: 50,
                          height: 48,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Dr. Akhilesh Das Gupta Stadium',
                              style: TextStyle(
                                color: palette.ink,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Cricket, sports and campus events',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: palette.ink),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: onDirections,
                    icon: Icon(Icons.navigation_rounded, size: 16),
                    label: Text('Show route to stadium'),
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

class _MapDot extends StatelessWidget {
  const _MapDot({required this.color, required this.icon, this.large = false});
  final Color color;
  final IconData icon;
  final bool large;
  @override
  Widget build(BuildContext context) => Container(
    width: large ? 38 : 30,
    height: large ? 38 : 30,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 2.5),
      boxShadow: const [
        BoxShadow(
          color: Color(0x26071A3D),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Icon(
      icon,
      color: large ? const Color(0xFF1B2B2A) : Colors.white,
      size: large ? 17 : 13,
    ),
  );
}

class _CampusPreviewPainter extends CustomPainter {
  const _CampusPreviewPainter({required this.palette});
  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final dark = palette.isDark;
    Color tone(int light, int night) => Color(dark ? night : light);
    final park = Paint()..color = tone(0xFFCFE6DC, 0xFF1B3A32);
    final park2 = Paint()..color = tone(0xFFD9EBE3, 0xFF1E4038);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-.05 * w, .18 * h, .33 * w, .42 * h),
        const Radius.circular(24),
      ),
      park,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(.72 * w, .58 * h, .36 * w, .52 * h),
        const Radius.circular(28),
      ),
      park2,
    );

    final road = Paint()
      ..color = tone(0xFFFDFCF7, 0xFF3A4B48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final roadEdge = Paint()
      ..color = tone(0xFFE6D9D4, 0xFF4B5F5B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final roads = <Path>[
      Path()
        ..moveTo(-12, h * .73)
        ..cubicTo(w * .23, h * .82, w * .34, h * .49, w * .55, h * .55)
        ..cubicTo(w * .77, h * .61, w * .76, h * .28, w + 12, h * .24),
      Path()
        ..moveTo(w * .35, -10)
        ..cubicTo(w * .32, h * .25, w * .58, h * .31, w * .55, h * .55)
        ..cubicTo(w * .5, h * .78, w * .63, h * .85, w * .58, h + 8),
      Path()
        ..moveTo(-10, h * .3)
        ..cubicTo(w * .18, h * .32, w * .21, h * .1, w * .4, h * .12),
    ];
    for (final path in roads) {
      canvas.drawPath(path, road);
      canvas.drawPath(path, roadEdge);
    }

    final buildingFill = Paint()..color = tone(0xFFFFFFFF, 0xFF24322F);
    final buildingSide = Paint()..color = tone(0xFFE3D5CF, 0xFF0E1615);
    final buildingLine = Paint()
      ..color = tone(0xFFD8C8C1, 0xFF55706A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final buildings = <Rect>[
      Rect.fromLTWH(w * .04, h * .07, w * .16, h * .12),
      Rect.fromLTWH(w * .23, h * .10, w * .13, h * .13),
      Rect.fromLTWH(w * .67, h * .1, w * .15, h * .16),
      Rect.fromLTWH(w * .81, h * .33, w * .14, h * .13),
      Rect.fromLTWH(w * .09, h * .67, w * .18, h * .16),
      Rect.fromLTWH(w * .4, h * .7, w * .12, h * .13),
      Rect.fromLTWH(w * .68, h * .69, w * .16, h * .13),
      Rect.fromLTWH(w * .83, h * .82, w * .13, h * .13),
    ];
    for (final rect in buildings) {
      final side = rect.shift(const Offset(4, 4));
      canvas.drawRRect(
        RRect.fromRectAndRadius(side, const Radius.circular(5)),
        buildingSide,
      );
      final rounded = RRect.fromRectAndRadius(rect, const Radius.circular(5));
      canvas.drawRRect(rounded, buildingFill);
      canvas.drawRRect(rounded, buildingLine);
      final window = Paint()..color = tone(0xFFCDD9D1, 0xFF6A8580);
      for (var i = 1; i <= 2; i++) {
        canvas.drawLine(
          Offset(rect.left + rect.width * i / 3, rect.top + 4),
          Offset(rect.left + rect.width * i / 3, rect.bottom - 4),
          window..strokeWidth = 1,
        );
      }
    }

    final route = Path()
      ..moveTo(w * .13, h * .79)
      ..cubicTo(w * .26, h * .72, w * .38, h * .69, w * .46, h * .55)
      ..cubicTo(w * .53, h * .43, w * .54, h * .31, w * .54, h * .2);
    final routeOutline = Paint()
      ..color = dark ? palette.heroDeep : Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final routePaint = Paint()
      ..color = dark ? palette.accent : palette.hero
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(route, routeOutline);
    final metric = route.computeMetrics().first;
    var distance = 0.0;
    while (distance < metric.length) {
      final end = (distance + 9).clamp(0.0, metric.length).toDouble();
      canvas.drawPath(metric.extractPath(distance, end), routePaint);
      distance += 15;
    }
  }

  @override
  bool shouldRepaint(covariant _CampusPreviewPainter oldDelegate) =>
      oldDelegate.palette != palette;
}
