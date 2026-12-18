import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'bbdu_data.dart';

class CampusMapPoint {
  const CampusMapPoint({
    required this.placeId,
    required this.latitude,
    required this.longitude,
    required this.buildingHeight,
  });

  final String placeId;
  final double latitude;
  final double longitude;
  final double buildingHeight;

  AppEntry get place => campusPlaces.firstWhere((entry) => entry.id == placeId);
}

// Campus centre is an OpenStreetMap feature coordinate. Facility pins are
// approximate guide points inferred from BBDU's public campus diagrams and
// should be replaced with a university supplied GIS/floor plan before release.
const campusMapCenter = MapCoordinate(26.88568, 81.05817);

const campusMapPoints = <CampusMapPoint>[
  CampusMapPoint(
    placeId: 'place-library',
    latitude: 26.88625,
    longitude: 81.05868,
    buildingHeight: 42,
  ),
  CampusMapPoint(
    placeId: 'place-hostel',
    latitude: 26.88480,
    longitude: 81.05910,
    buildingHeight: 32,
  ),
  CampusMapPoint(
    placeId: 'place-gym',
    latitude: 26.88590,
    longitude: 81.05900,
    buildingHeight: 22,
  ),
  CampusMapPoint(
    placeId: 'place-labs',
    latitude: 26.88650,
    longitude: 81.05790,
    buildingHeight: 48,
  ),
  CampusMapPoint(
    placeId: 'place-stadium',
    latitude: 26.88378,
    longitude: 81.05817,
    buildingHeight: 20,
  ),
  CampusMapPoint(
    placeId: 'place-auditorium',
    latitude: 26.88615,
    longitude: 81.05735,
    buildingHeight: 28,
  ),
  CampusMapPoint(
    placeId: 'place-mall',
    latitude: 26.88590,
    longitude: 81.05925,
    buildingHeight: 24,
  ),
  CampusMapPoint(
    placeId: 'place-bank',
    latitude: 26.88560,
    longitude: 81.05865,
    buildingHeight: 18,
  ),
  CampusMapPoint(
    placeId: 'place-dental',
    latitude: 26.88510,
    longitude: 81.05745,
    buildingHeight: 30,
  ),
  CampusMapPoint(
    placeId: 'place-transport',
    latitude: 26.88460,
    longitude: 81.05780,
    buildingHeight: 16,
  ),
  CampusMapPoint(
    placeId: 'place-incubation',
    latitude: 26.88690,
    longitude: 81.05820,
    buildingHeight: 30,
  ),
  CampusMapPoint(
    placeId: 'place-radio',
    latitude: 26.88530,
    longitude: 81.05885,
    buildingHeight: 18,
  ),
];

@immutable
class MapCoordinate {
  const MapCoordinate(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  static MapCoordinate fromPosition(double latitude, double longitude) =>
      MapCoordinate(latitude, longitude);

  double distanceTo(MapCoordinate other) {
    const earthRadius = 6371000.0;
    final lat1 = latitude * math.pi / 180;
    final lat2 = other.latitude * math.pi / 180;
    final deltaLat = (other.latitude - latitude) * math.pi / 180;
    final deltaLon = (other.longitude - longitude) * math.pi / 180;
    final a =
        math.pow(math.sin(deltaLat / 2), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(deltaLon / 2), 2);
    return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  double bearingTo(MapCoordinate other) {
    final lat1 = latitude * math.pi / 180;
    final lat2 = other.latitude * math.pi / 180;
    final deltaLon = (other.longitude - longitude) * math.pi / 180;
    final y = math.sin(deltaLon) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(deltaLon);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  String get compassDirection {
    const directions = <String>['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    return directions[((bearingTo(campusMapCenter) + 22.5) ~/ 45) % 8];
  }
}

String formatDistance(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}

String formatWalkingTime(double meters) {
  final minutes = (meters / 78).ceil().clamp(1, 999);
  return minutes < 60
      ? '$minutes min walk'
      : '${minutes ~/ 60} hr ${minutes % 60} min';
}
