import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/bbdu_data.dart';
import '../data/campus_locations.dart';
import '../services/platform_bridge.dart';

const _ink = Color(0xFF183D35);
const _plum = Color(0xFF183D35);
const _cream = Color(0xFFF7F5EF);
const _paper = Color(0xFFFBFAF6);
const _muted = Color(0xFF65756B);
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
      backgroundColor: _cream,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final query = _placeQuery.toLowerCase().trim();
          final filtered = campusMapPoints
              .where((point) => point.place.searchable.contains(query))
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
                  const Text(
                    'Find a campus place',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    autofocus: true,
                    onChanged: (value) =>
                        setSheetState(() => _placeQuery = value),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded),
                      hintText: 'Library, hostel, stadium…',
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
                          tileColor: _paper,
                          leading: SvgPicture.asset(
                            'assets/icons/map-pin.svg',
                            width: 38,
                            height: 45,
                          ),
                          title: Text(
                            point.place.title,
                            style: const TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Text(point.place.category),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.pop(sheetContext, point),
                        );
                      },
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 7),
                    child: Text(
                      'Campus pins are guide locations and need confirmation from BBDU.',
                      style: TextStyle(color: _muted, fontSize: 10),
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
    final selected = _selected;
    final distance = selected == null
        ? null
        : (_location ?? campusMapCenter).distanceTo(
            MapCoordinate(selected.latitude, selected.longitude),
          );
    return Scaffold(
      backgroundColor: const Color(0xFFE4E9E3),
      appBar: AppBar(
        backgroundColor: _cream,
        foregroundColor: _ink,
        titleSpacing: 8,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'BBDU campus',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            Text(
              'Live map · 12 tagged places',
              style: TextStyle(color: _muted, fontSize: 10),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Search places',
            onPressed: _showPlacePicker,
            icon: const Icon(Icons.search_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 9),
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
                textStyle: const WidgetStatePropertyAll(
                  TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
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
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onScaleStart: (details) {
                    _gestureCenter = _center;
                    _gestureZoom = _zoom;
                  },
                  onScaleUpdate: (details) {
                    final nextZoom =
                        (_gestureZoom + math.log(details.scale) / math.ln2)
                            .clamp(14.0, 19.0)
                            .toDouble();
                    final baseZoom = nextZoom.floor();
                    final scale = math.pow(2, nextZoom - baseZoom).toDouble();
                    final x =
                        _longitudeToPixel(_gestureCenter.longitude, baseZoom) -
                        details.focalPointDelta.dx / scale;
                    final y =
                        _latitudeToPixel(_gestureCenter.latitude, baseZoom) -
                        details.focalPointDelta.dy / scale;
                    setState(() {
                      _center = _worldToCoordinate(x, y, baseZoom);
                      _zoom = nextZoom;
                    });
                  },
                  onDoubleTap: () => _changeZoom(1),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: 0,
                      end: _isThreeDimensional ? .34 : 0,
                    ),
                    duration: const Duration(milliseconds: 440),
                    curve: Curves.easeInOutCubic,
                    builder: (context, tilt, child) => Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, .00055)
                        ..rotateX(tilt),
                      child: child,
                    ),
                    child: Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        Positioned.fill(
                          child: ColoredBox(
                            color: const Color(0xFFE5EDE4),
                            child: _buildTileGrid(size),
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
                        if (_locationError != null)
                          Positioned(
                            left: 16,
                            right: 16,
                            top: 75,
                            child: _LocationErrorBanner(
                              message: _locationError!,
                              onRetry: () => _requestLocation(),
                            ),
                          ),
                        for (final point in campusMapPoints)
                          _buildPlaceMarker(point, points[point]!, selected),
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
                );
              },
            ),
          ),
          Positioned(
            left: 12,
            top: 12,
            child: _MapStatusPill(
              locating: _isLocating,
              hasLocation: _location != null,
              coordinate: _location,
            ),
          ),
          Positioned(
            right: 12,
            top: 88,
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
                  tooltip: 'Show all campus places',
                  icon: Icons.layers_rounded,
                  onPressed: () => _animateCamera(campusMapCenter, zoom: 17.2),
                ),
              ],
            ),
          ),
          Positioned(
            left: 12,
            bottom: selected == null ? 142 : 205,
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
                      )
                    : _SelectedPlaceCard(
                        key: ValueKey(selected.placeId),
                        point: selected,
                        distance: distance ?? 0,
                        isFromDevice: _location != null,
                        showRoute: _showRoutePreview,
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

  Widget _buildTileGrid(Size size) {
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
            width: _tileSize * scale,
            height: _tileSize * scale,
            child: FutureBuilder<File?>(
              future: _tileFiles.putIfAbsent(key, () => _loadMapTile(key, url)),
              builder: (context, snapshot) {
                final file = snapshot.data;
                if (file == null) {
                  return const ColoredBox(color: Color(0xFFE5EDE4));
                }
                return Image.file(
                  file,
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const ColoredBox(
                    color: Color(0xFFE5EDE4),
                    child: Center(
                      child: Icon(Icons.map_outlined, color: Color(0xFF98B89F)),
                    ),
                  ),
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
  ) {
    final place = point.place;
    final isSelected = selected?.placeId == point.placeId;
    final showLabel = isSelected;
    return Positioned(
      left: position.dx - 22,
      top: position.dy - 43,
      child: Semantics(
        button: true,
        label: 'Show ${place.title} on campus map',
        child: GestureDetector(
          onTap: () => _selectPoint(point),
          child: SizedBox(
            width: 44,
            height: 50,
            child: Stack(
              alignment: Alignment.bottomCenter,
              clipBehavior: Clip.none,
              children: [
                if (_isThreeDimensional)
                  Positioned(
                    bottom: 18,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutBack,
                      width: isSelected ? 31 : 26,
                      height: isSelected ? 29 : 24,
                      transform: Matrix4.rotationZ(isSelected ? -.08 : .07),
                      transformAlignment: Alignment.center,
                      child: SvgPicture.asset('assets/icons/building-3d.svg'),
                    ),
                  ),
                AnimatedScale(
                  scale: isSelected ? 1.13 : 1,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  child: SvgPicture.asset(
                    'assets/icons/map-pin.svg',
                    width: 28,
                    height: 36,
                  ),
                ),
                if (showLabel)
                  Positioned(
                    bottom: 46,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 190),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _ink,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Text(
                        place.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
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
        : 'Campus guide · approximate pins';
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .96),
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
            color: hasLocation ? _locationBlue : _plum,
            size: 15,
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (currentCoordinate != null)
                Text(
                  '${currentCoordinate.latitude.toStringAsFixed(5)}, ${currentCoordinate.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(color: _muted, fontSize: 8),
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
      color: emphasized ? _plum : Colors.white.withValues(alpha: .96),
      elevation: 2,
      borderRadius: BorderRadius.circular(14),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: emphasized ? Colors.white : _ink, size: 20),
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
            const Icon(
              Icons.location_disabled_rounded,
              color: Colors.white,
              size: 17,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white, fontSize: 10),
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _BrowseMapCard extends StatelessWidget {
  const _BrowseMapCard({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _paper,
      elevation: 5,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 12, 12, 13),
          child: Row(
            children: [
              SvgPicture.asset('assets/icons/building-3d.svg', width: 49),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Explore 12 tagged places',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Tap a pin or search for a destination',
                      style: TextStyle(color: _muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.expand_less_rounded, color: _plum),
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
    required this.onDirections,
    required this.onDetails,
  });

  final CampusMapPoint point;
  final double distance;
  final bool isFromDevice;
  final bool showRoute;
  final VoidCallback onDirections;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final place = point.place;
    return Material(
      color: _paper,
      elevation: 7,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SvgPicture.asset('assets/icons/building-3d.svg', width: 43),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${isFromDevice ? 'From your location' : 'From campus centre'} · ${formatDistance(distance)} · ${formatWalkingTime(distance)}',
                        style: const TextStyle(color: _muted, fontSize: 9),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Place details',
                  onPressed: onDetails,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.info_outline_rounded, color: _plum),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDetails,
                    icon: const Icon(Icons.menu_book_rounded, size: 16),
                    label: const Text('Details'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _ink,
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
                    label: Text(
                      showRoute ? 'Hide route preview' : 'Preview route here',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: _plum,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Approximate route preview · stays in BBDU One · campus pin is approximate.',
              style: TextStyle(color: _muted, fontSize: 8),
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
      color: Colors.white.withValues(alpha: .95),
      borderRadius: BorderRadius.circular(8),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        child: Text(
          '© OpenStreetMap contributors',
          style: TextStyle(
            color: _ink,
            fontSize: 8,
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
      ..color = const Color(0xFF2F966B)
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
