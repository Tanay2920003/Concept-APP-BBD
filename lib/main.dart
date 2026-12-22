import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/app_preferences.dart';
import 'data/bbdu_data.dart';
import 'data/campus_locations.dart';
import 'data/demo_student.dart';
import 'data/student_store.dart';
import 'screens/campus_map_screen.dart';
import 'screens/campus_screen.dart';
import 'screens/demo_student_center.dart';
import 'screens/entry_search.dart';
import 'screens/explore_screen.dart';
import 'screens/home_screen.dart';
import 'screens/in_app_workspace.dart';
import 'screens/library_screen.dart';
import 'screens/saved_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/student_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/bbdu_public_site.dart';
import 'services/platform_bridge.dart';
import 'ui/entry_cards.dart';
import 'ui/app_ui.dart';
import 'ui/bottom_bar.dart';

const _todoTab = 2;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  // Read before the first frame so the saved theme never flashes.
  final preferences = AppPreferences.decode(
    await PlatformBridge.loadPreferences(),
  );
  runApp(BbduOneApp(preferences: preferences));
}

class BbduOneApp extends StatefulWidget {
  const BbduOneApp({super.key, this.preferences = const AppPreferences()});

  final AppPreferences preferences;

  @override
  State<BbduOneApp> createState() => _BbduOneAppState();
}

class _BbduOneAppState extends State<BbduOneApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final PageController _pageController;
  int _tab = 0;
  Set<String> _saved = <String>{};
  bool _savedChanged = false;

  /// Rebuilds pages opened above the shell when bookmarks or settings change.
  final ValueNotifier<int> _shellChanges = ValueNotifier(0);
  List<AppEntry> _latestNotices = notices;
  final StudentStore _store = StudentStore();
  String _noticeSourceLabel = 'Saved copy. Pull down to refresh.';
  bool _isRefreshingNotices = false;
  late AppPreferences _prefs = widget.preferences;

  @override
  void initState() {
    super.initState();
    _tab = _prefs.defaultTab;
    _pageController = PageController(initialPage: _tab);
    _readSaved();
    _store.load();
    if (_prefs.autoRefreshNotices) {
      _refreshLatestNotices();
    }
  }

  void _updatePreferences(AppPreferences next) {
    setState(() => _prefs = next);
    PlatformBridge.savePreferences(next.encode());
  }

  @override
  void dispose() {
    _pageController.dispose();
    _store.dispose();
    _shellChanges.dispose();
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
        _noticeSourceLabel =
            'From bbdu.ac.in, updated ${shortDate(DateTime.now())}';
      } else if (!_noticeSourceLabel.startsWith('From')) {
        _noticeSourceLabel = 'Saved copy. Pull down to try again.';
      }
      _isRefreshingNotices = false;
    });
    if (refreshed == null && showFailureMessage) {
      final appContext = _navigatorKey.currentContext;
      if (appContext != null) {
        ScaffoldMessenger.of(appContext).showSnackBar(
          const SnackBar(
            content: Text(
              'Notices could not be refreshed. Showing the saved copy.',
            ),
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

  void _clearSavedItems() {
    setState(() {
      _savedChanged = true;
      _saved.clear();
    });
    PlatformBridge.saveIds(_saved);
    _shellChanges.value++;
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
    _shellChanges.value++;
  }

  void _open(AppEntry entry) {
    // Services that are student records open the record itself.
    final section = switch (entry.id) {
      'service-results' => 4,
      'service-fees' => 2,
      'service-erp' || 'service-student-support' => 0,
      _ => null,
    };
    if (section != null) {
      _openStudentCenter(section);
      return;
    }
    _navigatorKey.currentState?.push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (_, animation, secondaryAnimation) => InAppWorkspaceScreen(
          entry: entry,
          notices: _latestNotices,
          onOpenStudentCenter: _openStudentCenter,
          onOpenCampusMap: () =>
              _openCampusMap(entry.type == EntryType.place ? entry.id : null),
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
    // Programs and places get a quick-look sheet; the rest open directly.
    if (entry.type != EntryType.program && entry.type != EntryType.place) {
      _open(entry);
      return;
    }
    final appContext = _navigatorKey.currentContext;
    if (appContext == null) return;
    showEntryDetails(
      appContext,
      entry: entry,
      isSaved: _saved.contains(entry.id),
      onToggleSaved: () => _toggleSaved(entry),
      onOpen: () =>
          hasMapPin(entry.id) ? _openCampusMap(entry.id) : _open(entry),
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

  void _pushPage(Widget Function(BuildContext context) build) {
    _navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => ValueListenableBuilder(
          valueListenable: _shellChanges,
          builder: (context, _, _) => build(context),
        ),
      ),
    );
  }

  void _openLibrary() => _pushPage(
    (_) => LibraryScreen(
      store: _store,
      showSample: _prefs.showSampleBadges,
      savedIds: _saved,
      onOpen: _showEntry,
      onToggleSaved: _toggleSaved,
    ),
  );

  void _openCourses() => _pushPage(
    (context) => Scaffold(
      appBar: AppBar(),
      body: ExploreScreen(
        onOpen: _showEntry,
        onToggleSaved: _toggleSaved,
        savedIds: _saved,
        palette: AppPalette.of(context),
        prefs: _prefs,
      ),
    ),
  );

  void _openSettings() => _pushPage(
    (_) => SettingsScreen(
      preferences: _prefs,
      onPreferencesChanged: _updatePreferences,
      savedCount: _saved.length,
      onOpenSaved: _showSaved,
      onOpenStudentCenter: () => _openStudentCenter(0),
      onClearSaved: _clearSavedItems,
      onResetStudentTools: _store.resetToSample,
    ),
  );

  Future<void> _showMore() async {
    final appContext = _navigatorKey.currentContext;
    if (appContext == null) return;
    final open = await showMoreMenu(appContext, [
      (Icons.local_library_rounded, 'Campus library', _openLibrary),
      (Icons.explore_rounded, 'Courses', _openCourses),
      (Icons.settings_rounded, 'Settings', _openSettings),
    ]);
    open?.call();
  }

  /// The to-do list has its own tab; other records open above the shell.
  void _openRecord(int section) =>
      section == 5 ? _selectTab(_todoTab) : _openStudentCenter(section);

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
              store: _store,
              initialSection: initialSection,
              showSample: _prefs.showSampleBadges,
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

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'BBDU Campus',
    debugShowCheckedModeBanner: false,
    navigatorKey: _navigatorKey,
    theme: buildAppTheme(Brightness.light, _prefs.accent),
    darkTheme: buildAppTheme(Brightness.dark, _prefs.accent),
    themeMode: switch (_prefs.themePreference) {
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
      AppThemePreference.system => ThemeMode.system,
    },
    home: AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: _prefs.seenWelcome
          ? Builder(builder: _buildShell)
          : WelcomeScreen(
              onStart: () =>
                  _updatePreferences(_prefs.copyWith(seenWelcome: true)),
            ),
    ),
  );

  Widget _buildShell(BuildContext context) {
    final palette = AppPalette.of(context);
    Widget belowStatusBar(Widget child) =>
        SafeArea(bottom: false, child: child);
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _selectTab(0);
      },
      child: AnnotatedRegion(
        value: overlayStyle(lightIcons: palette.isDark),
        child: Scaffold(
          extendBody: true,
          resizeToAvoidBottomInset: false,
          body: PageView(
            controller: _pageController,
            onPageChanged: (index) => setState(() => _tab = index),
            children: [
              HomeScreen(
                store: _store,
                prefs: _prefs,
                onSearch: _showSearch,
                onSaved: _showSaved,
                savedCount: _saved.length,
                onOpenStudentCenter: _openRecord,
                onOpenMap: _openCampusMap,
                onRefresh: () =>
                    _refreshLatestNotices(showFailureMessage: true),
                latestNotices: _latestNotices,
                noticeSourceLabel: _noticeSourceLabel,
                onOpen: _showEntry,
                onAllNotices: () => _open(
                  resources.firstWhere(
                    (entry) => entry.id == 'service-notices',
                  ),
                ),
                onToggleSaved: _toggleSaved,
                savedIds: _saved,
              ),
              belowStatusBar(
                CampusScreen(
                  onOpen: _showEntry,
                  onToggleSaved: _toggleSaved,
                  savedIds: _saved,
                  onOpenMap: _openCampusMap,
                  onDirections: () => _openCampusMap('place-stadium'),
                  palette: palette,
                  prefs: _prefs,
                ),
              ),
              belowStatusBar(
                ListenableBuilder(
                  listenable: _store,
                  builder: (_, _) => TodoPage(store: _store, asTab: true),
                ),
              ),
              belowStatusBar(
                StudentScreen(
                  store: _store,
                  prefs: _prefs,
                  onOpen: _showEntry,
                  onToggleSaved: _toggleSaved,
                  savedIds: _saved,
                  onOpenStudentCenter: _openRecord,
                ),
              ),
            ],
          ),
          bottomNavigationBar: ListenableBuilder(
            listenable: _store,
            builder: (_, _) => AppBottomBar(
              selectedIndex: _tab,
              openTasks: _store.openTasks.length,
              onSelected: _selectTab,
              onMore: _showMore,
            ),
          ),
        ),
      ),
    );
  }
}
