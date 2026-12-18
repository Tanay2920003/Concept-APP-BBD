import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'data/app_preferences.dart';
import 'data/bbdu_data.dart';
import 'data/demo_student.dart';
import 'screens/campus_map_screen.dart';
import 'screens/demo_student_center.dart';
import 'screens/in_app_workspace.dart';
import 'screens/settings_screen.dart';
import 'services/bbdu_public_site.dart';
import 'services/platform_bridge.dart';

// A new BBDU campus-journal direction: botanical ink, chalk and citron.
const _ink = Color(0xFF183D35);
const _plum = Color(0xFF183D35);
const _coral = Color(0xFFC4E66B);
const _cream = Color(0xFFF7F5EF);
const _paper = Color(0xFFFBFAF6);
const _muted = Color(0xFF65756B);
const _line = Color(0xFFD9DFD4);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BbduOneApp());
}

class BbduOneApp extends StatefulWidget {
  const BbduOneApp({super.key});

  @override
  State<BbduOneApp> createState() => _BbduOneAppState();
}

class _BbduOneAppState extends State<BbduOneApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final PageController _pageController;
  int _tab = 0;
  Set<String> _saved = <String>{};
  bool _savedChanged = false;
  bool _attendanceChanged = false;
  List<AppEntry> _latestNotices = notices;
  Map<String, List<int>> _attendance = copyDemoAttendance(
    demoAttendanceDefaults,
  );
  String _noticeSourceLabel = 'Saved snapshot · pull to refresh';
  bool _isRefreshingNotices = false;
  AppPreferences _prefs = const AppPreferences();

  @override
  void initState() {
    super.initState();
    _tab = _prefs.defaultTab;
    _pageController = PageController(initialPage: _tab);
    _readSaved();
    _readAttendance();
    if (_prefs.autoRefreshNotices) {
      _refreshLatestNotices();
    }
  }

  void _updatePreferences(AppPreferences next) {
    setState(() => _prefs = next);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == _tab) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _refreshLatestNotices({bool showFailureMessage = false}) async {
    if (_isRefreshingNotices) return;
    setState(() => _isRefreshingNotices = true);
    List<AppEntry>? refreshed;
    try {
      refreshed = await BbduPublicSite.fetchLatestNotices();
    } catch (_) {
      // Keep the bundled public snapshot available when the site is offline.
    }
    if (!mounted) return;
    setState(() {
      if (refreshed != null && refreshed.isNotEmpty) {
        _latestNotices = refreshed;
        final now = DateTime.now();
        final month = const [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ][now.month - 1];
        _noticeSourceLabel = 'Live · refreshed ${now.day} $month ${now.year}';
      } else if (!_noticeSourceLabel.startsWith('Live')) {
        _noticeSourceLabel = 'Saved snapshot · pull to retry';
      }
      _isRefreshingNotices = false;
    });
    if (refreshed == null && showFailureMessage) {
      final appContext = _navigatorKey.currentContext;
      if (appContext != null) {
        ScaffoldMessenger.of(appContext).showSnackBar(
          const SnackBar(
            content: Text('Could not refresh notices. Showing saved updates.'),
          ),
        );
      }
    }
  }

  Future<void> _readSaved() async {
    final ids = await PlatformBridge.loadSavedIds();
    if (!mounted || _savedChanged) return;
    setState(() => _saved = ids.toSet());
  }

  Future<void> _readAttendance() async {
    final encoded = await PlatformBridge.loadAttendance();
    if (encoded == null) return;
    try {
      final decoded = Map<String, dynamic>.from(jsonDecode(encoded) as Map);
      final records = <String, List<int>>{};
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is List && value.length >= 2 && value[0] is num && value[1] is num) {
          records[entry.key] = <int>[(value[0] as num).toInt(), (value[1] as num).toInt()];
        }
      }
      if (!mounted || _attendanceChanged || records.isEmpty) return;
      setState(() => _attendance = records);
    } catch (_) {
      // Keep the built-in fictional attendance example if local data is invalid.
    }
  }

  void _updateAttendance(Map<String, List<int>> attendance) {
    setState(() {
      _attendanceChanged = true;
      _attendance = copyDemoAttendance(attendance);
    });
    PlatformBridge.saveAttendance(jsonEncode(_attendance));
  }

  void _clearSavedItems() {
    setState(() {
      _savedChanged = true;
      _saved.clear();
    });
    PlatformBridge.saveIds(_saved);
  }

  void _resetStudentTools() {
    setState(() {
      _attendanceChanged = true;
      _attendance = copyDemoAttendance(demoAttendanceDefaults);
    });
    PlatformBridge.saveAttendance(jsonEncode(_attendance));
    PlatformBridge.saveStudyTasks('[]');
  }

  void _toggleSaved(AppEntry entry) {
    setState(() {
      _savedChanged = true;
      if (_saved.contains(entry.id)) {
        _saved.remove(entry.id);
      } else {
        _saved.add(entry.id);
      }
    });
    PlatformBridge.saveIds(_saved);
  }

  void _open(AppEntry entry) {
    _navigatorKey.currentState?.push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (_, animation, secondaryAnimation) => InAppWorkspaceScreen(
          entry: entry,
          notices: _latestNotices,
          onOpenStudentCenter: _openStudentCenter,
          onOpenCampusMap: _openCampusMap,
          onOpenEntry: _open,
          isSaved: _saved.contains(entry.id),
          onToggleSaved: () => _toggleSaved(entry),
        ),
        transitionsBuilder: (_, animation, secondaryAnimation, child) =>
            FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0, .025),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                child: child,
              ),
            ),
      ),
    );
  }

  void _showEntry(AppEntry entry) {
    final appContext = _navigatorKey.currentContext;
    if (appContext == null) return;
    showEntryDetails(
      appContext,
      entry: entry,
      isSaved: _saved.contains(entry.id),
      onToggleSaved: () => _toggleSaved(entry),
      onOpen: () => _open(entry),
    );
  }

  Future<void> _showSearch() async {
    final appContext = _navigatorKey.currentContext;
    if (appContext == null) return;
    final entry = await showSearch<AppEntry?>(
      context: appContext,
      delegate: BbduSearchDelegate(
        entries: <AppEntry>[
          ...allEntries.where((entry) => entry.type != EntryType.notice),
          ..._latestNotices,
        ],
        savedIds: _saved,
        onToggleSaved: _toggleSaved,
      ),
    );
    if (entry != null && mounted) _showEntry(entry);
  }

  void _showSaved() {
    _navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => SavedScreen(
          savedIds: _saved,
          allAvailableEntries: <AppEntry>[...allEntries, ..._latestNotices],
          onToggleSaved: _toggleSaved,
          onOpen: _showEntry,
        ),
      ),
    );
  }

  void _openCampusMap([String? initialPlaceId]) {
    _navigatorKey.currentState?.push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, animation, secondaryAnimation) => CampusMapScreen(
          onOpenPlace: _showEntry,
          initialPlaceId: initialPlaceId,
          initialThreeDimensional: _prefs.map3dDefault,
        ),
        transitionsBuilder: (_, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, .035),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _openStudentCenter([int initialSection = 0]) {
    _navigatorKey.currentState?.push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (_, animation, secondaryAnimation) =>
            DemoStudentCenterScreen(
              initialSection: initialSection,
              attendance: _attendance,
              onAttendanceChanged: _updateAttendance,
            ),
        transitionsBuilder: (_, animation, secondaryAnimation, child) =>
            FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
              child: child,
            ),
      ),
    );
  }

  void _openSettings() {
    _selectTab(4);
  }

  ThemeData _buildTheme(Brightness brightness) {
    final palette = AppPalette.from(brightness, _prefs.accent);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: palette.cream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: palette.plum,
        brightness: brightness,
      ).copyWith(
        primary: palette.plum,
        onPrimary: Colors.white,
        secondary: palette.accent,
        onSecondary: palette.onAccent,
        surface: palette.paper,
        onSurface: palette.ink,
        outline: palette.line,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.accent,
          foregroundColor: palette.onAccent,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.ink,
          side: BorderSide(color: palette.line),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.ink,
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          fontFamily: 'serif',
          fontSize: 30,
          height: 1.12,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
          color: palette.ink,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'serif',
          fontSize: 24,
          height: 1.16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
          color: palette.ink,
        ),
        titleLarge: TextStyle(
          fontFamily: 'serif',
          fontSize: 19,
          height: 1.2,
          fontWeight: FontWeight.w700,
          color: palette.ink,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          height: 1.25,
          fontWeight: FontWeight.w700,
          color: palette.ink,
        ),
        bodyLarge: TextStyle(fontSize: 15, height: 1.45, color: palette.ink),
        bodyMedium: TextStyle(fontSize: 13, height: 1.4, color: palette.muted),
        labelLarge: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.paper,
        hintStyle: TextStyle(color: palette.muted, fontSize: 14),
        prefixIconColor: palette.muted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.accent, width: 1.6),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = switch (_prefs.themePreference) {
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
      AppThemePreference.system => ThemeMode.system,
    };

    return MaterialApp(
      title: 'BBDU Campus Concept',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: themeMode,
      home: Builder(
        builder: (context) {
          final palette = AppPalette.from(
            Theme.of(context).brightness,
            _prefs.accent,
          );
          return Scaffold(
            backgroundColor: palette.cream,
            extendBody: true,
            body: SafeArea(
              bottom: false,
              child: PageView(
                controller: _pageController,
                physics: const PageScrollPhysics(),
                onPageChanged: (index) => setState(() => _tab = index),
                children: [
                  HomeScreen(
                    onTab: _selectTab,
                    onSearch: _showSearch,
                    onSaved: _showSaved,
                    onOpenSettings: _openSettings,
                    savedCount: _saved.length,
                    attendancePercent: attendancePercentage(_attendance),
                    onOpenStudentCenter: _openStudentCenter,
                    onRefresh: () =>
                        _refreshLatestNotices(showFailureMessage: true),
                    latestNotices: _latestNotices,
                    noticeSourceLabel: _noticeSourceLabel,
                    onOpen: _showEntry,
                    onToggleSaved: _toggleSaved,
                    savedIds: _saved,
                    palette: palette,
                    prefs: _prefs,
                  ),
                  ExploreScreen(
                    onOpen: _showEntry,
                    onToggleSaved: _toggleSaved,
                    savedIds: _saved,
                    palette: palette,
                    prefs: _prefs,
                  ),
                  CampusScreen(
                    onOpen: _showEntry,
                    onToggleSaved: _toggleSaved,
                    savedIds: _saved,
                    onOpenMap: _openCampusMap,
                    onDirections: () => _openCampusMap('place-library'),
                    palette: palette,
                    prefs: _prefs,
                  ),
                  HubScreen(
                    onOpen: _showEntry,
                    onToggleSaved: _toggleSaved,
                    savedIds: _saved,
                    onOpenStudentCenter: _openStudentCenter,
                    attendancePercent: attendancePercentage(_attendance),
                    onOpenSettings: _openSettings,
                    palette: palette,
                    prefs: _prefs,
                  ),
                  SettingsScreen(
                    embedded: true,
                    preferences: _prefs,
                    onPreferencesChanged: _updatePreferences,
                    savedCount: _saved.length,
                    onOpenSaved: _showSaved,
                    onOpenStudentCenter: () => _openStudentCenter(0),
                    onClearSaved: _clearSavedItems,
                    onResetStudentTools: _resetStudentTools,
                  ),
                ],
              ),
            ),
            bottomNavigationBar: _BottomNavigationBar(
              selectedIndex: _tab,
              onSelected: _selectTab,
              palette: palette,
            ),
          );
        },
      ),
    );
  }
}

class _BottomNavigationBar extends StatelessWidget {
  const _BottomNavigationBar({
    required this.selectedIndex,
    required this.onSelected,
    required this.palette,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final AppPalette palette;

  static const _destinations = <({String label, String asset})>[
    (label: 'Home', asset: 'assets/icons/nav-home.svg'),
    (label: 'Academics', asset: 'assets/icons/nav-explore.svg'),
    (label: 'Campus', asset: 'assets/icons/nav-campus.svg'),
    (label: 'Student', asset: 'assets/icons/nav-student.svg'),
    (label: 'Settings', asset: 'assets/icons/nav-settings.svg'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Container(
          height: 68,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: palette.plum,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: palette.isDark ? 0.45 : 0.2,
                ),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = constraints.maxWidth / _destinations.length;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    left: selectedIndex * itemWidth,
                    top: 0,
                    bottom: 0,
                    width: itemWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(23),
                      ),
                    ),
                  ),
                  Row(
                    children: List.generate(_destinations.length, (index) {
                      final item = _destinations[index];
                      final selected = selectedIndex == index;
                      final contentColor = selected
                          ? palette.onAccent
                          : Colors.white.withValues(alpha: 0.75);
                      return Expanded(
                        child: Semantics(
                          button: true,
                          selected: selected,
                          label: '${item.label} tab',
                          child: Tooltip(
                            message: item.label,
                            child: InkWell(
                              onTap: () => onSelected(index),
                              borderRadius: BorderRadius.circular(23),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedScale(
                                    scale: selected ? 1.08 : 0.96,
                                    duration: const Duration(milliseconds: 240),
                                    curve: Curves.easeOutCubic,
                                    child: SvgPicture.asset(
                                      item.asset,
                                      width: 20,
                                      height: 20,
                                      colorFilter: ColorFilter.mode(
                                        contentColor,
                                        BlendMode.srcIn,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 200),
                                    style: TextStyle(
                                      color: contentColor,
                                      fontSize: 9.5,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      letterSpacing: selected ? 0.1 : 0,
                                    ),
                                    child: Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onTab,
    required this.onSearch,
    required this.onSaved,
    required this.onOpenSettings,
    required this.savedCount,
    required this.attendancePercent,
    required this.onOpenStudentCenter,
    required this.onRefresh,
    required this.latestNotices,
    required this.noticeSourceLabel,
    required this.onOpen,
    required this.onToggleSaved,
    required this.savedIds,
    required this.palette,
    required this.prefs,
  });

  final ValueChanged<int> onTab;
  final VoidCallback onSearch;
  final VoidCallback onSaved;
  final VoidCallback onOpenSettings;
  final int savedCount;
  final int attendancePercent;
  final ValueChanged<int> onOpenStudentCenter;
  final Future<void> Function() onRefresh;
  final List<AppEntry> latestNotices;
  final String noticeSourceLabel;
  final ValueChanged<AppEntry> onOpen;
  final ValueChanged<AppEntry> onToggleSaved;
  final Set<String> savedIds;
  final AppPalette palette;
  final AppPreferences prefs;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayClasses =
        demoWeeklySchedule[demoWeekdayFor(now)] ?? const <DemoClass>[];
    final greeting = switch (now.hour) {
      < 12 => 'Good morning',
      < 17 => 'Good afternoon',
      _ => 'Good evening',
    };
    final gap = prefs.compactCards ? 14.0 : 20.0;
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: palette.plum,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(20, 10, 20, prefs.compactCards ? 96 : 104),
        children: [
          Row(
            children: [
              Text(
                'BBDU',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  color: palette.ink,
                ),
              ),
              const SizedBox(width: 12),
              Container(width: 1, height: 26, color: palette.line),
              const SizedBox(width: 12),
              Text(
                'CAMPUS CONCEPT',
                style: TextStyle(
                  color: palette.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.15,
                ),
              ),
              const Spacer(),
              _TopIconAction(
                tooltip: 'Search the concept',
                onPressed: onSearch,
                palette: palette,
                icon: Icon(Icons.search_rounded, color: palette.ink, size: 20),
              ),
              const SizedBox(width: 6),
              _TopIconAction(
                tooltip: 'Saved items',
                onPressed: onSaved,
                palette: palette,
                icon: Badge(
                  isLabelVisible: savedCount > 0,
                  label: Text('$savedCount'),
                  backgroundColor: palette.accent,
                  textColor: palette.onAccent,
                  child: Icon(
                    Icons.bookmark_border_rounded,
                    color: palette.ink,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _TopIconAction(
                tooltip: 'Settings',
                onPressed: onOpenSettings,
                palette: palette,
                icon: Icon(
                  Icons.settings_outlined,
                  color: palette.ink,
                  size: 20,
                ),
              ),
            ],
          ),
          SizedBox(height: gap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOUR STUDENT DAY',
                      style: TextStyle(
                        color: palette.muted,
                        fontSize: 9,
                        letterSpacing: 1.35,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '$greeting, ${demoStudent.name.split(' ').first}.',
                      style: TextStyle(
                        color: palette.ink,
                        fontFamily: 'serif',
                        fontSize: 27,
                        height: 1.08,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      prefs.showSampleBadges
                          ? '${demoStudent.program} · ${demoStudent.semester} · SAMPLE DATA'
                          : '${demoStudent.program} · ${demoStudent.semester}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Semantics(
                button: true,
                label: 'Open fictional student profile',
                child: InkWell(
                  onTap: () => onOpenStudentCenter(0),
                  borderRadius: BorderRadius.circular(30),
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.accent, width: 2),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/images/student-demo-avatar.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: palette.line),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _DashboardMetric(
                    label: prefs.showSampleBadges
                        ? 'Attendance · sample'
                        : 'Attendance',
                    value: '$attendancePercent%',
                    palette: palette,
                    onTap: () => onOpenStudentCenter(3),
                  ),
                ),
                Container(width: 1, height: 34, color: palette.line),
                Expanded(
                  child: _DashboardMetric(
                    label: 'SGPA',
                    value: '8.45',
                    palette: palette,
                    onTap: () => onOpenStudentCenter(4),
                  ),
                ),
                Container(width: 1, height: 34, color: palette.line),
                Expanded(
                  child: _DashboardMetric(
                    label: 'Today',
                    value:
                        '${todayClasses.length} ${todayClasses.length == 1 ? 'class' : 'classes'}',
                    palette: palette,
                    onTap: () => onOpenStudentCenter(1),
                  ),
                ),
              ],
            ),
          ),
          if (prefs.showClassReminders) ...[
            SizedBox(height: gap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: _EditorialHeading(
                    title: 'Today’s classes',
                    palette: palette,
                  ),
                ),
                TextButton(
                  onPressed: () => onOpenStudentCenter(1),
                  child: const Text('TIMETABLE'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (todayClasses.isNotEmpty)
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [palette.plum, const Color(0xFF23574B)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: palette.isDark ? 0.35 : 0.12,
                      ),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => onOpenStudentCenter(1),
                    borderRadius: BorderRadius.circular(22),
                    child: Padding(
                      padding: EdgeInsets.all(prefs.compactCards ? 14 : 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                              prefs.showSampleBadges
                                  ? 'FIRST CLASS TODAY · SAMPLE'
                                  : 'FIRST CLASS TODAY',
                              style: TextStyle(
                                color: palette.onAccent,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            todayClasses.first.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'serif',
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${todayClasses.first.time}  ·  ${todayClasses.first.location}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              const Text(
                                'OPEN MY DAY',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .9,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Icon(
                                Icons.arrow_forward_rounded,
                                color: palette.accent,
                                size: 16,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.mint,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: palette.line),
                ),
                child: Text(
                  'No sample classes today. Your planner and campus tools are ready when you need them.',
                  style: TextStyle(color: palette.ink, fontSize: 12, height: 1.4),
                ),
              ),
            ...todayClasses
                .skip(1)
                .take(2)
                .map(
                  (item) => _SampleClassRow(
                    time: item.time.split('–').first,
                    title: item.title,
                    location: prefs.showSampleBadges
                        ? '${item.location} · Sample'
                        : item.location,
                    palette: palette,
                    onTap: () => onOpenStudentCenter(1),
                  ),
                ),
            SizedBox(height: gap - 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: _EditorialHeading(
                    title: 'Fee snapshot',
                    palette: palette,
                  ),
                ),
                TextButton(
                  onPressed: () => onOpenStudentCenter(2),
                  child: const Text('VIEW DETAILS'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Material(
              color: palette.card,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                onTap: () => onOpenStudentCenter(2),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: EdgeInsets.all(prefs.compactCards ? 13 : 16),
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
                          color: palette.peach,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.account_balance_wallet_outlined,
                          color: palette.ink,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              prefs.showSampleBadges
                                  ? 'SAMPLE BALANCE DUE'
                                  : 'BALANCE DUE',
                              style: TextStyle(
                                color: palette.muted,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: .8,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              formatRupees(demoStudent.balanceDue),
                              style: TextStyle(
                                color: palette.ink,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Due date · ${demoStudent.dueDate}',
                              style: TextStyle(
                                color: palette.muted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: palette.ink,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          SizedBox(height: gap - 2),
          Text(
            'YOUR SHORTCUTS',
            style: TextStyle(
              color: palette.muted,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              _StudentQuickLink(
                icon: Icons.event_note_outlined,
                label: 'Classes',
                palette: palette,
                onTap: () => onOpenStudentCenter(1),
              ),
              const SizedBox(width: 8),
              _StudentQuickLink(
                icon: Icons.receipt_long_outlined,
                label: 'Fees',
                palette: palette,
                onTap: () => onOpenStudentCenter(2),
              ),
              const SizedBox(width: 8),
              _StudentQuickLink(
                icon: Icons.grade_outlined,
                label: 'Results',
                palette: palette,
                onTap: () => onOpen(resources[5]),
              ),
              const SizedBox(width: 8),
              _StudentQuickLink(
                icon: Icons.place_outlined,
                label: 'Campus',
                palette: palette,
                onTap: () => onTab(2),
              ),
            ],
          ),
          SizedBox(height: gap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _EditorialHeading(
                  title: 'On your radar',
                  palette: palette,
                ),
              ),
              TextButton(
                onPressed: () => onOpen(resources[4]),
                child: const Text('ALL UPDATES'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              noticeSourceLabel,
              style: TextStyle(color: palette.muted, fontSize: 10),
            ),
          ),
          if (latestNotices.isEmpty)
            _HomeNoticeTile(
              title: 'No saved notices available',
              subtitle: 'Pull down to refresh the public feed.',
              palette: palette,
              onTap: null,
            )
          else
            ...latestNotices
                .take(2)
                .map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _HomeNoticeTile(
                      title: entry.title,
                      subtitle: entry.subtitle,
                      palette: palette,
                      onTap: () => onOpen(entry),
                      isSaved: savedIds.contains(entry.id),
                      onSave: () => onToggleSaved(entry),
                    ),
                  ),
                ),
          const SizedBox(height: 10),
          Text(
            'Independent concept · not affiliated with BBDU. Student data is fictional.',
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.muted, fontSize: 10, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _TopIconAction extends StatelessWidget {
  const _TopIconAction({
    required this.tooltip,
    required this.onPressed,
    required this.palette,
    required this.icon,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final AppPalette palette;
  final Widget icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(
      color: palette.card,
      shape: BoxShape.circle,
      border: Border.all(color: palette.line),
    ),
    child: IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      icon: icon,
    ),
  );
}

class _DashboardMetric extends StatelessWidget {
  const _DashboardMetric({
    required this.label,
    required this.value,
    required this.palette,
    required this.onTap,
  });
  final String label;
  final String value;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: palette.ink,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: palette.muted, fontSize: 9),
          ),
        ],
      ),
    ),
  );
}

class _EditorialHeading extends StatelessWidget {
  const _EditorialHeading({required this.title, required this.palette});
  final String title;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: TextStyle(
      color: palette.ink,
      fontFamily: 'serif',
      fontSize: 23,
      fontWeight: FontWeight.w700,
      letterSpacing: -.35,
    ),
  );
}

class _SampleClassRow extends StatelessWidget {
  const _SampleClassRow({
    required this.time,
    required this.title,
    required this.location,
    required this.palette,
    required this.onTap,
  });
  final String time;
  final String title;
  final String location;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.line),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: palette.lilac,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  time,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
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
                      location,
                      style: TextStyle(color: palette.muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: palette.muted, size: 18),
            ],
          ),
        ),
      ),
    ),
  );
}

class _StudentQuickLink extends StatelessWidget {
  const _StudentQuickLink({
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.line),
          ),
          child: Column(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: palette.lilac,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: palette.ink, size: 18),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _HomeNoticeTile extends StatelessWidget {
  const _HomeNoticeTile({
    required this.title,
    required this.subtitle,
    required this.palette,
    required this.onTap,
    this.isSaved = false,
    this.onSave,
  });

  final String title;
  final String subtitle;
  final AppPalette palette;
  final VoidCallback? onTap;
  final bool isSaved;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 10, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'BBDU UPDATE',
                        style: TextStyle(
                          color: palette.onAccent,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 14,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
              if (onSave != null)
                IconButton(
                  tooltip: isSaved ? 'Remove saved notice' : 'Save notice',
                  visualDensity: VisualDensity.compact,
                  onPressed: onSave,
                  icon: Icon(
                    isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: isSaved ? palette.ink : palette.muted,
                    size: 19,
                  ),
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  color: palette.muted,
                  size: 18,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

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
      padding: EdgeInsets.fromLTRB(18, 10, 18, compact ? 96 : 104),
      children: [
        Text(
          'Find your direction',
          style: TextStyle(
            color: palette.ink,
            fontFamily: 'serif',
            fontSize: 28,
            height: 1.08,
            fontWeight: FontWeight.w700,
            letterSpacing: -.4,
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 34,
            height: 3,
            decoration: BoxDecoration(
              color: palette.accent,
              borderRadius: BorderRadius.circular(9),
            ),
          ),
        ),
        const SizedBox(height: 9),
        Text(
          'Browse programs from BBDU’s public course catalog.',
          style: TextStyle(color: palette.muted, fontSize: 13),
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
          height: 39,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: ['All', 'UG', 'PG', 'PhD']
                .map(
                  (level) {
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
                  },
                )
                .toList(),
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
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              items: <String>['All schools', ...schools, 'Research']
                  .map(
                    (school) => DropdownMenuItem(
                      value: school,
                      child: Text(
                        school,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: palette.ink, fontSize: 13),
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
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: palette.ink,
                ),
              ),
            ),
            const Spacer(),
            Icon(Icons.tune_rounded, size: 16, color: palette.muted),
            const SizedBox(width: 5),
            Text(
              'Filters update as you type',
              style: TextStyle(fontSize: 10, color: palette.muted),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (visible.isEmpty)
          const _EmptyState(
            icon: Icons.search_off_rounded,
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
          'Course titles and summaries are a public-site snapshot. Confirm current eligibility, duration and fees on the official course page.',
          style: TextStyle(color: palette.muted, fontSize: 11, height: 1.4),
        ),
      ],
    );
  }
}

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
        ? entries.where((entry) => entry.id != 'place-library').toList()
        : entries;
    return ListView(
      padding: EdgeInsets.fromLTRB(18, 10, 18, compact ? 96 : 104),
      children: [
        Text(
          'Campus guide',
          style: TextStyle(
            color: palette.ink,
            fontFamily: 'serif',
            fontSize: 28,
            height: 1.08,
            fontWeight: FontWeight.w700,
            letterSpacing: -.4,
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 34,
            height: 3,
            decoration: BoxDecoration(
              color: palette.accent,
              borderRadius: BorderRadius.circular(9),
            ),
          ),
        ),
        const SizedBox(height: 9),
        Text(
          'Find your place',
          style: TextStyle(color: palette.muted, fontSize: 13),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded),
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
          onOpenLibrary: () => widget.onOpen(campusPlaces.first),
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
              TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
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
                    _view == 'Places' ? 'Explore campus' : 'Find your community',
                    style: TextStyle(
                      color: palette.ink,
                      fontFamily: 'serif',
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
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
                      fontSize: 10,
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
                color: palette.lilac,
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
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    entry.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: palette.muted, fontSize: 10),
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
    required this.onOpenLibrary,
    required this.palette,
  });
  final VoidCallback onOpenMap;
  final VoidCallback onDirections;
  final VoidCallback onOpenLibrary;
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
                      const CustomPaint(painter: _CampusPreviewPainter()),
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
                                'BBDU CITY',
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: .75,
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
                          icon: Icons.local_library_rounded,
                          large: true,
                        ),
                      ),
                      Positioned(
                        right: 44,
                        top: 38,
                        child: _MapDot(
                          color: palette.plum,
                          icon: Icons.science_rounded,
                        ),
                      ),
                      Positioned(
                        right: 83,
                        bottom: 40,
                        child: _MapDot(
                          color: palette.plum,
                          icon: Icons.sports_soccer_rounded,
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
                            '12 campus places',
                            style: TextStyle(
                              color: palette.ink,
                              fontSize: 9,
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
                  onTap: onOpenLibrary,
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
                              'Central Library',
                              style: TextStyle(
                                color: palette.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Books · research · student spaces',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.muted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: palette.ink,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: FilledButton.icon(
                    onPressed: onDirections,
                    icon: const Icon(Icons.navigation_rounded, size: 16),
                    label: const Text('Preview route'),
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
    child: Icon(icon, color: Colors.white, size: large ? 17 : 13),
  );
}

class _CampusPreviewPainter extends CustomPainter {
  const _CampusPreviewPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final park = Paint()..color = const Color(0xFFCEE4C8);
    final park2 = Paint()..color = const Color(0xFFD7E9CF);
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
      ..color = const Color(0xFFFDFCF7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final roadEdge = Paint()
      ..color = const Color(0xFFD7D8CB)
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

    final buildingFill = Paint()..color = const Color(0xFFFFFCF4);
    final buildingSide = Paint()..color = const Color(0xFFE8E1D3);
    final buildingLine = Paint()
      ..color = const Color(0xFFD3CCBD)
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
      final window = Paint()..color = const Color(0xFFCDD9D1);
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
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final routePaint = Paint()
      ..color = _coral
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
  bool shouldRepaint(covariant _CampusPreviewPainter oldDelegate) => false;
}

class HubScreen extends StatefulWidget {
  const HubScreen({
    super.key,
    required this.onOpen,
    required this.onToggleSaved,
    required this.savedIds,
    required this.onOpenStudentCenter,
    required this.attendancePercent,
    required this.onOpenSettings,
    required this.palette,
    required this.prefs,
  });
  final ValueChanged<AppEntry> onOpen;
  final ValueChanged<AppEntry> onToggleSaved;
  final Set<String> savedIds;
  final ValueChanged<int> onOpenStudentCenter;
  final int attendancePercent;
  final VoidCallback onOpenSettings;
  final AppPalette palette;
  final AppPreferences prefs;

  @override
  State<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends State<HubScreen> {
  final TextEditingController _search = TextEditingController();
  String _category = 'All';
  static const _categories = <String>[
    'All',
    'Admissions',
    'Academics',
    'Examinations',
    'Library',
    'Campus',
    'Support',
    'Careers',
    'Community',
    'Help',
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final visible = resources
        .where(
          (entry) =>
              (_category == 'All' || entry.category == _category) &&
              (query.isEmpty || entry.searchable.contains(query)),
        )
        .toList();
    final palette = widget.palette;
    final prefs = widget.prefs;
    return ListView(
      padding: EdgeInsets.fromLTRB(18, 10, 18, prefs.compactCards ? 96 : 104),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Student hub',
                style: TextStyle(
                  color: palette.ink,
                  fontFamily: 'serif',
                  fontSize: 27,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.4,
                ),
              ),
            ),
            _TopIconAction(
              tooltip: 'Settings',
              onPressed: widget.onOpenSettings,
              palette: palette,
              icon: Icon(
                Icons.settings_outlined,
                color: palette.ink,
                size: 20,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _StudentSpaceHero(
          onTap: () => widget.onOpenStudentCenter(0),
          palette: palette,
          showSampleBadge: prefs.showSampleBadges,
        ),
        const SizedBox(height: 14),
        _StudentOverview(
          attendancePercent: widget.attendancePercent,
          palette: palette,
          showSampleBadge: prefs.showSampleBadges,
          onFees: () => widget.onOpenStudentCenter(2),
          onReceipts: () => widget.onOpenStudentCenter(2),
        ),
        const SizedBox(height: 20),
        Text(
          'My academics',
          style: TextStyle(
            color: palette.ink,
            fontFamily: 'serif',
            fontSize: 21,
            fontWeight: FontWeight.w700,
            letterSpacing: -.3,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _AcademicShortcut(
              icon: Icons.calendar_month_outlined,
              label: 'Timetable',
              palette: palette,
              onTap: () => widget.onOpenStudentCenter(1),
            ),
            const SizedBox(width: 8),
            _AcademicShortcut(
              icon: Icons.auto_stories_outlined,
              label: 'Subjects',
              palette: palette,
              onTap: () => widget.onOpenStudentCenter(3),
            ),
            const SizedBox(width: 8),
            _AcademicShortcut(
              icon: Icons.bar_chart_rounded,
              label: 'Grades',
              palette: palette,
              onTap: () => widget.onOpenStudentCenter(4),
            ),
            const SizedBox(width: 8),
            _AcademicShortcut(
              icon: Icons.checklist_rounded,
              label: 'Planner',
              palette: palette,
              onTap: () => widget.onOpenStudentCenter(5),
            ),
          ],
        ),
        const SizedBox(height: 15),
        _AcademicsBanner(
          palette: palette,
          onTap: () => widget.onOpenStudentCenter(5),
        ),
        const SizedBox(height: 22),
        Text(
          'Student services',
          style: TextStyle(
            color: palette.ink,
            fontFamily: 'serif',
            fontSize: 21,
            fontWeight: FontWeight.w700,
            letterSpacing: -.3,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Search services and resources',
          ),
        ),
        const SizedBox(height: 13),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: _categories
                .map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: _category == category,
                      selectedColor: palette.peach,
                      labelStyle: TextStyle(
                        color: _category == category ? palette.ink : palette.muted,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setState(() => _category = category),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 14),
        ...visible.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: GenericEntryCard(
              entry: entry,
              isSaved: widget.savedIds.contains(entry.id),
              onOpen: () => widget.onOpen(entry),
              onSave: () => widget.onToggleSaved(entry),
            ),
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Live student records need an authorized BBDU connection. This concept uses sample data and does not ask for passwords or payment OTPs.',
          style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
        ),
      ],
    );
  }
}

class _StudentSpaceHero extends StatelessWidget {
  const _StudentSpaceHero({
    required this.onTap,
    required this.palette,
    required this.showSampleBadge,
  });
  final VoidCallback onTap;
  final AppPalette palette;
  final bool showSampleBadge;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: palette.isDark ? 0.35 : 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Material(
          color: palette.plum,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 214,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/campus_hero.png',
                    fit: BoxFit.cover,
                    alignment: const Alignment(.85, .35),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          palette.plum,
                          palette.plum.withValues(alpha: 0.92),
                          palette.plum.withValues(alpha: 0.7),
                        ],
                        stops: const [0, .56, 1],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Student space',
                          style: TextStyle(
                            color: Colors.white,
                            fontFamily: 'serif',
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.35,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Container(
                          width: 34,
                          height: 3,
                          decoration: BoxDecoration(
                            color: palette.accent,
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Container(
                              width: 53,
                              height: 53,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: palette.accent.withValues(alpha: 0.8),
                                  width: 1.6,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Image.asset(
                                'assets/images/student-demo-avatar.png',
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Center(
                                      child: Text(
                                        'AS',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontFamily: 'serif',
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Aarav Student',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  const Text(
                                    'B.Tech · CSE',
                                    style: TextStyle(
                                      color: Color(0xFFDCE6F2),
                                      fontSize: 11,
                                    ),
                                  ),
                                  if (showSampleBadge) ...[
                                    const SizedBox(height: 7),
                                    _DemoAccountPill(palette: palette),
                                  ],
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoAccountPill extends StatelessWidget {
  const _DemoAccountPill({required this.palette});
  final AppPalette palette;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: palette.accent,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      'DEMO ACCOUNT',
      style: TextStyle(
        color: palette.onAccent,
        fontSize: 8,
        fontWeight: FontWeight.w900,
        letterSpacing: .45,
      ),
    ),
  );
}

class _StudentOverview extends StatelessWidget {
  const _StudentOverview({
    required this.onFees,
    required this.onReceipts,
    required this.attendancePercent,
    required this.palette,
    required this.showSampleBadge,
  });
  final VoidCallback onFees;
  final VoidCallback onReceipts;
  final int attendancePercent;
  final AppPalette palette;
  final bool showSampleBadge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _StudentMetric(
                  label: 'Attendance',
                  value: '$attendancePercent%',
                  icon: Icons.event_available_rounded,
                  palette: palette,
                ),
              ),
              Container(width: 1, height: 39, color: palette.line),
              Expanded(
                child: _StudentMetric(
                  label: 'Balance',
                  value: formatRupees(demoStudent.balanceDue),
                  icon: Icons.account_balance_wallet_outlined,
                  palette: palette,
                ),
              ),
              Container(width: 1, height: 39, color: palette.line),
              Expanded(
                child: _StudentMetric(
                  label: 'CGPA',
                  value: '8.4',
                  icon: Icons.workspace_premium_outlined,
                  palette: palette,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          SizedBox(
            width: double.infinity,
            height: 45,
            child: FilledButton.icon(
              onPressed: onFees,
              icon: const Icon(Icons.receipt_long_rounded, size: 17),
              label: const Text('View fee ledger'),
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: palette.onAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: palette.paper,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onReceipts,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      color: palette.ink,
                      size: 17,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Receipts · 2',
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: palette.muted,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (showSampleBadge) ...[
            const SizedBox(height: 8),
            Text(
              'Fictional demo values · never used for payment or assessment.',
              style: TextStyle(color: palette.muted, fontSize: 9),
            ),
          ],
        ],
      ),
    );
  }
}

class _StudentMetric extends StatelessWidget {
  const _StudentMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.palette,
  });
  final String label;
  final String value;
  final IconData icon;
  final AppPalette palette;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: palette.lilac,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: palette.ink, size: 15),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: palette.muted, fontSize: 9),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              color: palette.ink,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    ),
  );
}

class _AcademicShortcut extends StatelessWidget {
  const _AcademicShortcut({
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final AppPalette palette;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 82,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.line),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: palette.lilac,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: palette.ink),
              ),
              const SizedBox(height: 7),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _AcademicsBanner extends StatelessWidget {
  const _AcademicsBanner({required this.onTap, required this.palette});
  final VoidCallback onTap;
  final AppPalette palette;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [palette.plum, const Color(0xFF23574B)],
      ),
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: palette.isDark ? 0.3 : 0.1),
          blurRadius: 14,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 78,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'PLAN YOUR WEEK',
                        style: TextStyle(
                          color: palette.accent,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Assignments & due dates',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'serif',
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_rounded, color: palette.accent),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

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
    final p = AppPalette.from(Theme.of(context).brightness, AppAccent.citron);
    final entries = widget.allAvailableEntries
        .where((entry) => _savedIds.contains(entry.id))
        .toSet()
        .toList();
    return Scaffold(
      backgroundColor: p.cream,
      appBar: AppBar(
        title: Text(
          'Saved items',
          style: TextStyle(
            color: p.ink,
            fontFamily: 'serif',
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: p.cream,
        foregroundColor: p.ink,
        surfaceTintColor: Colors.transparent,
      ),
      body: entries.isEmpty
          ? const _EmptyState(
              icon: Icons.bookmark_border_rounded,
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
    final p = palette ?? AppPalette.from(Theme.of(context).brightness, AppAccent.citron);
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: EdgeInsets.all(compact ? 12 : 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: p.lilac,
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
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.muted, fontSize: 11),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 5,
                      children: [
                        _Tag(
                          label: entry.level == 'PG'
                              ? 'Postgraduate'
                              : entry.level == 'PhD'
                              ? 'Doctoral'
                              : 'Undergraduate',
                          color: p.lilac,
                          foreground: p.ink,
                        ),
                        if (entry.duration != null)
                          _Tag(
                            label: entry.duration!,
                            color: p.mint,
                            foreground: p.ink,
                          ),
                        if (entry.programFee != null)
                          _Tag(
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
                        fontSize: 11,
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

class NoticeCard extends StatelessWidget {
  const NoticeCard({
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
    final p = AppPalette.from(Theme.of(context).brightness, AppAccent.citron);
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 12, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.lilac,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(entry.icon, color: p.ink, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.subtitle,
                      style: TextStyle(
                        color: p.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isSaved ? 'Remove saved item' : 'Save notice',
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

  Color _tint(AppPalette p) => switch (entry.type) {
    EntryType.program => p.lilac,
    EntryType.notice => p.peach,
    EntryType.place => p.mint,
    EntryType.club => p.lilac,
    EntryType.service => p.lilac,
  };

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.from(Theme.of(context).brightness, AppAccent.citron);
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 13, 8, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _tint(p),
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
                        fontSize: 13,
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
                      style: TextStyle(fontSize: 11, color: p.muted),
                    ),
                    const SizedBox(height: 7),
                    _Tag(
                      label: entry.category,
                      color: _tint(p),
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

class _Tag extends StatelessWidget {
  const _Tag({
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
          fontSize: 9,
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({super.key, required this.title, required this.caption});
  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'serif',
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: _ink,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(caption, style: const TextStyle(fontSize: 11, color: _muted)),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.from(Theme.of(context).brightness, AppAccent.citron);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: p.lilac,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: p.ink, size: 30),
            ),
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
              style: TextStyle(color: p.muted, fontSize: 12, height: 1.4),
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
  final p = AppPalette.from(Theme.of(context).brightness, AppAccent.citron);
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
                      _Tag(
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
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              entry.description,
              style: TextStyle(color: p.ink, fontSize: 14, height: 1.5),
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
              onPressed: onOpen,
              icon: Icon(
                entry.type == EntryType.place
                    ? Icons.map_outlined
                    : Icons.arrow_forward_rounded,
                size: 18,
              ),
              label: const Text('View concept details'),
              style: FilledButton.styleFrom(
                backgroundColor: _coral,
                foregroundColor: _plum,
                minimumSize: const Size.fromHeight(50),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (entry.type == EntryType.program) ...[
              const SizedBox(height: 9),
              const Text(
                'This concept provides a program preview and a local interest draft. Current eligibility, fees and deadlines require university confirmation.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: _muted, height: 1.4),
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
        color: _paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _plum, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: _muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    color: _ink,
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
  String get searchFieldLabel => 'Programs, notices, services…';

  @override
  ThemeData appBarTheme(BuildContext context) => Theme.of(context).copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: _cream,
      foregroundColor: _ink,
      elevation: 0,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      hintStyle: TextStyle(color: _muted),
    ),
  );

  @override
  List<Widget> buildActions(BuildContext context) => [
    if (query.isNotEmpty)
      IconButton(
        onPressed: () => query = '',
        icon: const Icon(Icons.clear_rounded),
      ),
  ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
    onPressed: () => close(context, null),
    icon: const Icon(Icons.arrow_back_rounded),
  );

  @override
  Widget buildResults(BuildContext context) => _buildMatches(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildMatches(context);

  Widget _buildMatches(BuildContext context) {
    final results = _matches;
    if (results.isEmpty)
      return const _EmptyState(
        icon: Icons.search_off_rounded,
        title: 'No results yet',
        body: 'Try another program, place, club or service.',
      );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      children: [
        if (query.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'Popular shortcuts',
              style: TextStyle(
                color: _muted,
                fontSize: 12,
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
              onSave: () => onToggleSaved(entry),
            ),
          ),
        ),
      ],
    );
  }
}
