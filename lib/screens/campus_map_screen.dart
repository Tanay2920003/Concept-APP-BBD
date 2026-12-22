import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/app_preferences.dart';
import '../data/bbdu_data.dart';
import '../data/campus_locations.dart';
import '../services/platform_bridge.dart';

const _locationBlue = Color(0xFF367FF5);
const _osmTileUrl = 'https://tile.openstreetmap.org';
const _tileSize = 256.0;

final HttpClient _mapHttpClient = HttpClient()..maxConnectionsPerHost = 4;
final Directory _mapCacheDirectory = Directory(
  '${Directory.systemTemp.path}${Platform.pathSeparator}bbdu_one_map_tiles',
);

class CampusMapScreen extends StatefulWidget {
  const CampusMapScreen({
    super.key,
    required this.onOpenPlace,
    this.initialPlaceId,
    this.initialThreeDimensional = true,
  });

  final ValueChanged<AppEntry> onOpenPlace;
  final String? initialPlaceId;
  final bool initialThreeDimensional;

  @override
  State<CampusMapScreen> createState() => _CampusMapScreenState();
}

class _CampusMapScreenState extends State<CampusMapScreen>
    with TickerProviderStateMixin {
  final Map<String, Future<File?>> _tileFiles = <String, Future<File?>>{};
  late final AnimationController _cameraAnimation;
  late final AnimationController _routeAnimation;
  late final AnimationController _locationPulse;
  late final Animation<double> _cameraCurve;
  StreamSubscription<Map<String, double>>? _locationSubscription;
  MapCoordinate _center = campusMapCenter;
  MapCoordinate? _location;
  CampusMapPoint? _selected;
  MapCoordinate _cameraFrom = campusMapCenter;
  MapCoordinate _cameraTo = campusMapCenter;
  double _zoom = 17.2;
  double _cameraZoomFrom = 17.2;
  double _cameraZoomTo = 17.2;
  double _gestureZoom = 17.2;
  MapCoordinate _gestureCenter = campusMapCenter;
  bool _isThreeDimensional = true;
  bool _isLocating = false;
  bool _showRoutePreview = false;
  String? _locationError;
  String _placeQuery = '';

  @override
  void initState() {
    super.initState();
    _isThreeDimensional = widget.initialThreeDimensional;
    final initialPlaceId = widget.initialPlaceId;
    if (initialPlaceId != null) {
      for (final point in campusMapPoints) {
        if (point.placeId == initialPlaceId) {
          _selected = point;
          _showRoutePreview = true;
          final start = campusMapCenter;
          final destination = MapCoordinate(point.latitude, point.longitude);
          _cameraTo = MapCoordinate(
            (start.latitude + destination.latitude) / 2,
            (start.longitude + destination.longitude) / 2,
          );
          _cameraZoomTo = 18.2;
          break;
        }
      }
    }
    _cameraAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
    _cameraCurve = CurvedAnimation(
      parent: _cameraAnimation,
      curve: Curves.easeOutCubic,
    );
    _cameraAnimation.addListener(_handleCameraAnimation);
    _routeAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    if (_showRoutePreview) _routeAnimation.forward();
    if (_showRoutePreview) _cameraAnimation.forward();
    _locationPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      lowerBound: .96,
      upperBound: 1.04,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    _cameraAnimation
      ..removeListener(_handleCameraAnimation)
      ..dispose();
    _routeAnimation.dispose();
    _locationPulse.dispose();
    super.dispose();
  }

  void _handleCameraAnimation() {
    final t = _cameraCurve.value;
    setState(() {
      _center = MapCoordinate(
        _cameraFrom.latitude + (_cameraTo.latitude - _cameraFrom.latitude) * t,
        _cameraFrom.longitude +
            (_cameraTo.longitude - _cameraFrom.longitude) * t,
      );
      _zoom = _cameraZoomFrom + (_cameraZoomTo - _cameraZoomFrom) * t;
    });
  }

  void _animateCamera(MapCoordinate coordinate, {double? zoom}) {
    _cameraFrom = _center;
    _cameraTo = coordinate;
    _cameraZoomFrom = _zoom;
    _cameraZoomTo = (zoom ?? _zoom).clamp(14.0, 19.0).toDouble();
    _cameraAnimation.forward(from: 0);
  }

  Future<void> _requestLocation({bool recenter = true}) async {
    if (_isLocating) return;
    setState(() {
      _isLocating = true;
      _locationError = null;
    });
    try {
      final permissionGranted =
          await PlatformBridge.requestLocationPermission();
      if (!permissionGranted) {
        throw const _LocationIssue(
          'Allow location access to show your position.',
        );
      }
      final position = await PlatformBridge.getCurrentLocation().timeout(
        const Duration(seconds: 18),
      );
      if (position == null ||
          !position.containsKey('latitude') ||
          !position.containsKey('longitude')) {
        throw const _LocationIssue(
          'Waiting for a GPS fix timed out. Try again outdoors.',
        );
      }
      if (!mounted) return;
      final coordinate = MapCoordinate(
        position['latitude']!,
        position['longitude']!,
      );
      setState(() {
        _location = coordinate;
        _locationError = null;
      });
      if (recenter) _animateCamera(coordinate, zoom: math.max(_zoom, 17.8));

      await _locationSubscription?.cancel();
      _locationSubscription = PlatformBridge.locationUpdates.listen(
        (next) {
          if (!mounted) return;
          setState(() {
            _location = MapCoordinate(next['latitude']!, next['longitude']!);
          });
        },
        onError: (_) {
          if (mounted) {
            setState(() => _locationError = 'Live location updates paused.');
          }
        },
      );
    } on _LocationIssue catch (issue) {
      if (mounted) setState(() => _locationError = issue.message);
    } on TimeoutException {
      if (mounted) {
        setState(
          () =>
              _locationError = 'Waiting for GPS timed out. Try again outdoors.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _locationError = 'Could not read your device location.');
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _selectPoint(CampusMapPoint point) {
    setState(() {
      _selected = point;
      _locationError = null;
      _showRoutePreview = false;
    });
    _routeAnimation.forward(from: 0);
    _animateCamera(
      MapCoordinate(point.latitude, point.longitude),
      zoom: math.max(_zoom, 18.1),
    );
  }

  void _toggleRoutePreview(CampusMapPoint point) {
    if (_showRoutePreview) {
      setState(() => _showRoutePreview = false);
      return;
    }
    final start = _location ?? campusMapCenter;
    final destination = MapCoordinate(point.latitude, point.longitude);
    final midpoint = MapCoordinate(
      (start.latitude + destination.latitude) / 2,
      (start.longitude + destination.longitude) / 2,
    );
    final distance = start.distanceTo(destination);
    final zoom = distance < 450
        ? 18.2
        : distance < 1300
        ? 17.3
        : 16.4;
    setState(() => _showRoutePreview = true);
    _routeAnimation.forward(from: 0);
    _animateCamera(midpoint, zoom: zoom);
  }

  void _changeZoom(double delta) {
    _animateCamera(_center, zoom: (_zoom + delta).clamp(14.0, 19.0).toDouble());
  }

  Future<void> _showPlacePicker() async {
    _placeQuery = '';
    final selected = await showModalBottomSheet<CampusMapPoint>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppPalette.of(context).cream,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final query = _placeQuery.toLowerCase().trim();
          final filtered = campusMapPoints
              .where(
                (point) => '${point.title} ${point.place.searchable}'
                    .toLowerCase()
                    .contains(query),
              )
              .toList();
          return Padding(
            padding: EdgeInsets.only(
              left: 18,
              right: 18,
              bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
            ),
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * .7,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Find a campus place',
                    style: TextStyle(
                      color: AppPalette.of(context).ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    autofocus: true,
                    onChanged: (value) =>
                        setSheetState(() => _placeQuery = value),
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded),
                      hintText: 'Hostel, stadium, auditorium…',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final point = filtered[index];
                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          tileColor: AppPalette.of(context).card,
                          leading: SvgPicture.asset(
                            'assets/icons/map-pin.svg',
                            width: 38,
                            height: 45,
                          ),
                          title: Text(
                            point.title,
                            style: TextStyle(
                              color: AppPalette.of(context).ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                          subtitle: Text(point.place.category),
                          trailing: Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.pop(sheetContext, point),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 7),
                    child: Text(
                      'Campus pins are guide locations and need confirmation from BBDU.',
                      style: TextStyle(
                        color: AppPalette.of(context).muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (selected != null && mounted) _selectPoint(selected);
  }

  void _openSelectedPlace() {
    final point = _selected;
    if (point == null) return;
    Navigator.pop(context);
    widget.onOpenPlace(point.place);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final selected = _selected;
    final distance = selected == null
        ? null
        : (_location ?? campusMapCenter).distanceTo(
            MapCoordinate(selected.latitude, selected.longitude),
          );
    return Scaffold(
      backgroundColor: palette.isDark
          ? const Color(0xFF16211F)
          : const Color(0xFFF1EBE7),
      appBar: AppBar(
        backgroundColor: palette.cream,
        foregroundColor: palette.ink,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 8,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Campus map',
              style: TextStyle(
                color: palette.ink,
                fontWeight: FontWeight.w800,
                fontSize: 19,
              ),
            ),
            Text(
              '${campusMapPoints.length} places',
              style: TextStyle(color: palette.muted, fontSize: 12),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Search places',
            onPressed: _showPlacePicker,
            icon: Icon(Icons.search_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('2D')),
                ButtonSegment(value: true, label: Text('3D')),
              ],
              selected: {_isThreeDimensional},
              onSelectionChanged: (selection) =>
                  setState(() => _isThreeDimensional = selection.first),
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
                  TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 10),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(constraints.maxWidth, constraints.maxHeight);
                final points = <CampusMapPoint, Offset>{};
                for (final point in campusMapPoints) {
                  points[point] = _coordinateToScreen(
                    MapCoordinate(point.latitude, point.longitude),
                    size,
                  );
                }
                final userOffset = _location == null
                    ? null
                    : _coordinateToScreen(_location!, size);
                final routeStart = _showRoutePreview
                    ? _coordinateToScreen(_location ?? campusMapCenter, size)
                    : null;
                final destinationOffset = selected == null
                    ? null
                    : points[selected];
                return Listener(
                  onPointerSignal: (event) {
                    if (event is PointerScrollEvent) {
                      final delta = event.scrollDelta.dy > 0 ? -0.45 : 0.45;
                      _changeZoom(delta);
                    }
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onScaleStart: (details) {
                      _gestureCenter = _center;
                      _gestureZoom = _zoom;
                    },
                    onScaleUpdate: (details) {
                      final nextZoom =
                          (_gestureZoom + math.log(details.scale) / math.ln2)
                              .clamp(14.5, 19.0)
                              .toDouble();
                      final baseZoom = nextZoom.floor();
                      final scale = math.pow(2, nextZoom - baseZoom).toDouble();
                      final x =
                          _longitudeToPixel(
                            _gestureCenter.longitude,
                            baseZoom,
                          ) -
                          details.focalPointDelta.dx / scale;
                      final y =
                          _latitudeToPixel(_gestureCenter.latitude, baseZoom) -
                          details.focalPointDelta.dy / scale;
                      setState(() {
                        _center = _worldToCoordinate(x, y, baseZoom);
                        _zoom = nextZoom;
                      });
                    },
                    onDoubleTap: () => _changeZoom(0.85),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0,
                        end: _isThreeDimensional ? .28 : 0,
                      ),
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeInOutCubic,
                      builder: (context, tilt, child) {
                        final tiltScale = 1.0 + tilt * 0.55;
                        return Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, .00048)
                            ..rotateX(tilt)
                            ..scaleByDouble(tiltScale, tiltScale, 1, 1),
                          child: child,
                        );
                      },
                      child: Stack(
                        clipBehavior: Clip.hardEdge,
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _MapBaseGridPainter(
                                isDark: palette.isDark,
                              ),
                              child: _buildTileGrid(size, palette),
                            ),
                          ),
                          if (routeStart != null && destinationOffset != null)
                            Positioned.fill(
                              child: AnimatedBuilder(
                                animation: _routeAnimation,
                                builder: (context, child) => CustomPaint(
                                  painter: _RoutePainter(
                                    start: routeStart,
                                    end: destinationOffset,
                                    progress: _routeAnimation.value,
                                  ),
                                ),
                              ),
                            ),
                          for (final point in campusMapPoints)
                            _buildPlaceMarker(
                              point,
                              points[point]!,
                              selected,
                              palette,
                            ),
                          if (userOffset != null)
                            Positioned(
                              left: userOffset.dx - 24,
                              top: userOffset.dy - 24,
                              child: IgnorePointer(
                                child: AnimatedBuilder(
                                  animation: _locationPulse,
                                  builder: (_, child) => Transform.scale(
                                    scale: _locationPulse.value,
                                    child: child,
                                  ),
                                  child: SvgPicture.asset(
                                    'assets/icons/location-pulse.svg',
                                    width: 48,
                                    height: 48,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            top: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MapStatusPill(
                  locating: _isLocating,
                  hasLocation: _location != null,
                  coordinate: _location,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: campusMapPoints.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        final allSelected = selected == null;
                        return _MapQuickChip(
                          label: 'All campus',
                          icon: Icons.explore_rounded,
                          selected: allSelected,
                          palette: palette,
                          onTap: () {
                            setState(() {
                              _selected = null;
                              _showRoutePreview = false;
                            });
                            _animateCamera(campusMapCenter, zoom: 17.0);
                          },
                        );
                      }
                      final point = campusMapPoints[index - 1];
                      final place = point.place;
                      final isSelected = selected == point;
                      return _MapQuickChip(
                        label: point.title,
                        icon: place.icon,
                        selected: isSelected,
                        palette: palette,
                        onTap: () => _selectPoint(point),
                      );
                    },
                  ),
                ),
                if (_locationError != null) ...[
                  const SizedBox(height: 8),
                  _LocationErrorBanner(
                    message: _locationError!,
                    onRetry: () => _requestLocation(),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            right: 12,
            top: 104,
            child: Column(
              children: [
                _MapActionButton(
                  tooltip: 'My location',
                  icon: _isLocating
                      ? Icons.hourglass_top_rounded
                      : Icons.my_location_rounded,
                  onPressed: () => _requestLocation(),
                  emphasized: _location != null,
                ),
                const SizedBox(height: 8),
                _MapActionButton(
                  tooltip: 'Zoom in',
                  icon: Icons.add_rounded,
                  onPressed: () => _changeZoom(.65),
                ),
                const SizedBox(height: 4),
                _MapActionButton(
                  tooltip: 'Zoom out',
                  icon: Icons.remove_rounded,
                  onPressed: () => _changeZoom(-.65),
                ),
                const SizedBox(height: 8),
                _MapActionButton(
                  tooltip: 'Recenter Campus map',
                  icon: Icons.center_focus_strong_rounded,
                  onPressed: () {
                    setState(() {
                      _selected = null;
                      _showRoutePreview = false;
                    });
                    _animateCamera(campusMapCenter, zoom: 17.1);
                  },
                ),
              ],
            ),
          ),
          Positioned(
            left: 12,
            bottom:
                (selected == null ? 96 : 196) +
                MediaQuery.viewPaddingOf(context).bottom,
            child: const _OsmAttribution(),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, .08),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: selected == null
                    ? _BrowseMapCard(
                        key: const ValueKey('browse-map'),
                        onTap: _showPlacePicker,
                        palette: palette,
                      )
                    : _SelectedPlaceCard(
                        key: ValueKey(selected.title),
                        point: selected,
                        distance: distance ?? 0,
                        isFromDevice: _location != null,
                        showRoute: _showRoutePreview,
                        palette: palette,
                        onClose: () => setState(() {
                          _selected = null;
                          _showRoutePreview = false;
                        }),
                        onDirections: () => _toggleRoutePreview(selected),
                        onDetails: _openSelectedPlace,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTileGrid(Size size, AppPalette palette) {
    final zoom = _zoom.floor();
    final scale = math.pow(2, _zoom - zoom).toDouble();
    final centerX = _longitudeToPixel(_center.longitude, zoom);
    final centerY = _latitudeToPixel(_center.latitude, zoom);
    final firstX = ((centerX * scale - size.width / 2) / (_tileSize * scale))
        .floor();
    final lastX = ((centerX * scale + size.width / 2) / (_tileSize * scale))
        .floor();
    final firstY = ((centerY * scale - size.height / 2) / (_tileSize * scale))
        .floor();
    final lastY = ((centerY * scale + size.height / 2) / (_tileSize * scale))
        .floor();
    final tileCount = 1 << zoom;
    final children = <Widget>[];
    for (var x = firstX; x <= lastX; x++) {
      final wrappedX = ((x % tileCount) + tileCount) % tileCount;
      for (var y = firstY; y <= lastY; y++) {
        if (y < 0 || y >= tileCount) continue;
        final left = size.width / 2 + (x * _tileSize - centerX) * scale;
        final top = size.height / 2 + (y * _tileSize - centerY) * scale;
        final key = '$zoom/$wrappedX/$y';
        final url = '$_osmTileUrl/$key.png';
        children.add(
          Positioned(
            left: left,
            top: top,
            width: _tileSize * scale + 0.5,
            height: _tileSize * scale + 0.5,
            child: FutureBuilder<File?>(
              future: _tileFiles.putIfAbsent(key, () => _loadMapTile(key, url)),
              builder: (context, snapshot) {
                final file = snapshot.data;
                if (file == null) {
                  return const SizedBox.shrink();
                }
                final image = Image.file(
                  file,
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                  frameBuilder:
                      (context, child, frame, wasSynchronouslyLoaded) {
                        if (wasSynchronouslyLoaded) return child;
                        return AnimatedOpacity(
                          opacity: frame == null ? 0 : 1,
                          duration: const Duration(milliseconds: 220),
                          child: child,
                        );
                      },
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                );
                if (!palette.isDark) return image;
                return ColorFiltered(
                  colorFilter: const ColorFilter.matrix(<double>[
                    -0.75,
                    0,
                    0,
                    0,
                    225,
                    0,
                    -0.72,
                    0,
                    0,
                    232,
                    0,
                    0,
                    -0.75,
                    0,
                    225,
                    0,
                    0,
                    0,
                    1,
                    0,
                  ]),
                  child: image,
                );
              },
            ),
          ),
        );
      }
    }
    return Stack(clipBehavior: Clip.hardEdge, children: children);
  }

  Future<File?> _loadMapTile(String key, String url) async {
    await _mapCacheDirectory.create(recursive: true);
    final cacheName = key.replaceAll('/', '_');
    final imageFile = File(
      '${_mapCacheDirectory.path}${Platform.pathSeparator}$cacheName.png',
    );
    final metadataFile = File(
      '${_mapCacheDirectory.path}${Platform.pathSeparator}$cacheName.json',
    );
    Map<String, dynamic> metadata = <String, dynamic>{};
    if (await metadataFile.exists()) {
      try {
        metadata = jsonDecode(
          await metadataFile.readAsString(),
        ) as Map<String, dynamic>;
      } catch (_) {
        metadata = <String, dynamic>{};
      }
    }
    final hasCachedImage = await imageFile.exists();
    final expiry = DateTime.tryParse(metadata['validTill']?.toString() ?? '');
    if (hasCachedImage && expiry != null && expiry.isAfter(DateTime.now())) {
      return imageFile;
    }

    try {
      final request = await _mapHttpClient.getUrl(Uri.parse(url));
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'BBDU One/1.0 (Android campus companion)',
      );
      final etag = metadata['etag']?.toString();
      if (hasCachedImage && etag != null && etag.isNotEmpty) {
        request.headers.set(HttpHeaders.ifNoneMatchHeader, etag);
      }
      final response = await request.close();
      if (response.statusCode == HttpStatus.notModified && hasCachedImage) {
        final validTill = _tileValidUntil(response.headers);
        await metadataFile.writeAsString(
          jsonEncode(<String, Object?>{
            'validTill': validTill.toIso8601String(),
            'etag': etag,
          }),
        );
        await response.drain<void>();
        return imageFile;
      }
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        if (hasCachedImage) return imageFile;
        return null;
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response) {
        bytes.add(chunk);
      }
      await imageFile.writeAsBytes(bytes.takeBytes(), flush: true);
      await metadataFile.writeAsString(
        jsonEncode(<String, Object?>{
          'validTill': _tileValidUntil(response.headers).toIso8601String(),
          'etag': response.headers.value(HttpHeaders.etagHeader),
        }),
      );
      return imageFile;
    } catch (_) {
      if (hasCachedImage) return imageFile;
      return null;
    }
  }

  DateTime _tileValidUntil(HttpHeaders headers) {
    const oneWeek = Duration(days: 7);
    var maxAge = oneWeek;
    final cacheControl = headers.value(HttpHeaders.cacheControlHeader);
    if (cacheControl != null) {
      for (final directive in cacheControl.split(',')) {
        final value = directive.trim().toLowerCase();
        if (value == 'no-cache' || value == 'no-store') {
          maxAge = Duration.zero;
        } else if (value.startsWith('max-age=')) {
          maxAge = Duration(
            seconds: int.tryParse(value.split('=').last) ?? oneWeek.inSeconds,
          );
        }
      }
    }
    return DateTime.now().add(maxAge);
  }

  Widget _buildPlaceMarker(
    CampusMapPoint point,
    Offset position,
    CampusMapPoint? selected,
    AppPalette palette,
  ) {
    final place = point.place;
    final isSelected = selected == point;
    final showLabel = isSelected || _zoom >= 17.4;
    return Positioned(
      left: position.dx - 24,
      top: position.dy - 44,
      child: Semantics(
        button: true,
        label: 'Show ${point.title} on campus map',
        child: GestureDetector(
          onTap: () => _selectPoint(point),
          child: SizedBox(
            width: 48,
            height: 52,
            child: Stack(
              alignment: Alignment.bottomCenter,
              clipBehavior: Clip.none,
              children: [
                if (isSelected)
                  Positioned(
                    bottom: 2,
                    child: Container(
                      width: 24,
                      height: 10,
                      decoration: BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                AnimatedScale(
                  scale: isSelected ? 1.16 : 1.0,
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutBack,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: isSelected ? palette.accent : palette.hero,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: isSelected ? 2.4 : 1.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.24),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Icon(
                          place.icon,
                          size: 16,
                          color: isSelected ? palette.onAccent : Colors.white,
                        ),
                      ),
                      Container(
                        width: 3,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isSelected ? palette.accent : palette.hero,
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (showLabel)
                  Positioned(
                    bottom: 48,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 160),
                      padding: EdgeInsets.symmetric(
                        horizontal: isSelected ? 10 : 8,
                        vertical: isSelected ? 5 : 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? palette.hero
                            : palette.card.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: isSelected ? palette.accent : palette.line,
                          width: isSelected ? 1.2 : 1,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x28000000),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        point.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isSelected ? Colors.white : palette.ink,
                          fontSize: isSelected ? 10.5 : 9.5,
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
    );
  }

  Offset _coordinateToScreen(MapCoordinate coordinate, Size size) {
    final zoom = _zoom.floor();
    final scale = math.pow(2, _zoom - zoom).toDouble();
    final centerX = _longitudeToPixel(_center.longitude, zoom);
    final centerY = _latitudeToPixel(_center.latitude, zoom);
    final x = _longitudeToPixel(coordinate.longitude, zoom);
    final y = _latitudeToPixel(coordinate.latitude, zoom);
    return Offset(
      size.width / 2 + (x - centerX) * scale,
      size.height / 2 + (y - centerY) * scale,
    );
  }

  double _longitudeToPixel(double longitude, int zoom) {
    final world = _tileSize * (1 << zoom);
    return (longitude + 180) / 360 * world;
  }

  double _latitudeToPixel(double latitude, int zoom) {
    final clampedLatitude = latitude.clamp(-85.0511, 85.0511);
    final sine = math.sin(clampedLatitude * math.pi / 180);
    final world = _tileSize * (1 << zoom);
    final mercator = math.log((1 + sine) / (1 - sine));
    return (1 - mercator / (2 * math.pi)) / 2 * world;
  }

  MapCoordinate _worldToCoordinate(double x, double y, int zoom) {
    final world = _tileSize * (1 << zoom);
    final longitude = x / world * 360 - 180;
    final n = math.pi - 2 * math.pi * y / world;
    final latitude =
        180 / math.pi * math.atan((math.exp(n) - math.exp(-n)) / 2);
    return MapCoordinate(
      latitude.clamp(-85.0511, 85.0511).toDouble(),
      ((longitude + 180) % 360 + 360) % 360 - 180,
    );
  }
}

class _LocationIssue implements Exception {
  const _LocationIssue(this.message);
  final String message;
}

class _MapStatusPill extends StatelessWidget {
  const _MapStatusPill({
    required this.locating,
    required this.hasLocation,
    required this.coordinate,
  });

  final bool locating;
  final bool hasLocation;
  final MapCoordinate? coordinate;

  @override
  Widget build(BuildContext context) {
    final currentCoordinate = coordinate;
    final message = locating
        ? 'Finding you…'
        : hasLocation
        ? 'Device location on'
        : 'Confirmed places only';
    return Container(
      decoration: BoxDecoration(
        color: AppPalette.of(context).card.withValues(alpha: .96),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1D241327),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasLocation ? Icons.my_location_rounded : Icons.explore_rounded,
            color: hasLocation ? _locationBlue : AppPalette.of(context).ink,
            size: 15,
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: TextStyle(
                  color: AppPalette.of(context).ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (currentCoordinate != null)
                Text(
                  '${currentCoordinate.latitude.toStringAsFixed(5)}, ${currentCoordinate.longitude.toStringAsFixed(5)}',
                  style: TextStyle(
                    color: AppPalette.of(context).muted,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MapActionButton extends StatelessWidget {
  const _MapActionButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.emphasized = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: emphasized
          ? AppPalette.of(context).hero
          : AppPalette.of(context).card.withValues(alpha: .96),
      elevation: 2,
      borderRadius: BorderRadius.circular(14),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(
          icon,
          color: emphasized ? Colors.white : AppPalette.of(context).ink,
          size: 20,
        ),
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 42, height: 42),
      ),
    );
  }
}

class _LocationErrorBanner extends StatelessWidget {
  const _LocationErrorBanner({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF4E2D20),
      borderRadius: BorderRadius.circular(15),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 5, 10),
        child: Row(
          children: [
            Icon(
              Icons.location_disabled_rounded,
              color: Colors.white,
              size: 17,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
            TextButton(onPressed: onRetry, child: Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _MapQuickChip extends StatelessWidget {
  const _MapQuickChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? palette.hero : palette.card.withValues(alpha: 0.94),
    borderRadius: BorderRadius.circular(99),
    elevation: selected ? 3 : 1,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: selected ? palette.accent : palette.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? palette.accent : palette.ink,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : palette.ink,
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MapBaseGridPainter extends CustomPainter {
  const _MapBaseGridPainter({required this.isDark});
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..color = isDark ? const Color(0xFF16211F) : const Color(0xFFF1EBE7);
    canvas.drawRect(Offset.zero & size, bg);

    final grid = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF1B2B2A)).withValues(
        alpha: 0.05,
      )
      ..strokeWidth = 1;
    const step = 36.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
  }

  @override
  bool shouldRepaint(covariant _MapBaseGridPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _BrowseMapCard extends StatelessWidget {
  const _BrowseMapCard({super.key, required this.onTap, required this.palette});
  final VoidCallback onTap;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.card,
      elevation: 6,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.fromLTRB(15, 13, 12, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: palette.line),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: palette.lilac,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.all(6),
                child: SvgPicture.asset('assets/icons/building-3d.svg'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Find a place',
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Tap a pin, or search all ${campusMapPoints.length}',
                      style: TextStyle(color: palette.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(Icons.expand_less_rounded, color: palette.ink),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectedPlaceCard extends StatelessWidget {
  const _SelectedPlaceCard({
    super.key,
    required this.point,
    required this.distance,
    required this.isFromDevice,
    required this.showRoute,
    required this.palette,
    required this.onClose,
    required this.onDirections,
    required this.onDetails,
  });

  final CampusMapPoint point;
  final double distance;
  final bool isFromDevice;
  final bool showRoute;
  final AppPalette palette;
  final VoidCallback onClose;
  final VoidCallback onDirections;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final place = point.place;
    return Material(
      color: palette.card,
      elevation: 8,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: palette.line),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: palette.lilac,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(place.icon, color: palette.ink, size: 22),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        point.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${isFromDevice ? 'From your location' : 'From campus centre'} · ${formatDistance(distance)} · ${formatWalkingTime(distance)}',
                        style: TextStyle(color: palette.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: onClose,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.close_rounded,
                    color: palette.muted,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDetails,
                    icon: Icon(Icons.menu_book_rounded, size: 16),
                    label: Text('Details'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.ink,
                      side: BorderSide(color: palette.line),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: onDirections,
                    icon: Icon(
                      showRoute ? Icons.close_rounded : Icons.route_rounded,
                      size: 17,
                    ),
                    label: Text(showRoute ? 'Hide route' : 'Show route'),
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: palette.onAccent,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'The line shows the direction, not the exact walking path.',
              style: TextStyle(color: palette.muted, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _OsmAttribution extends StatelessWidget {
  const _OsmAttribution();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppPalette.of(context).card.withValues(alpha: .95),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        child: Text(
          '© OpenStreetMap contributors',
          style: TextStyle(
            color: AppPalette.of(context).ink,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter({
    required this.start,
    required this.end,
    required this.progress,
  });

  final Offset start;
  final Offset end;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        start.dx + dx * .42 - dy * .12,
        start.dy + dy * .22 + dx * .12,
        start.dx + dx * .58 + dy * .12,
        start.dy + dy * .7 - dx * .12,
        end.dx,
        end.dy,
      );
    final metric = path.computeMetrics().first;
    final currentPath = metric.extractPath(0, metric.length * progress);
    final outline = Paint()
      ..color = Colors.white.withValues(alpha: .95)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final route = Paint()
      ..color = const Color(0xFF0F6A5F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(currentPath, outline);
    canvas.drawPath(currentPath, route);
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) =>
      start != oldDelegate.start ||
      end != oldDelegate.end ||
      progress != oldDelegate.progress;
}
