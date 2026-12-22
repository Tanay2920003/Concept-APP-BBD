import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'bbdu_data.dart';

class CampusMapPoint {
  const CampusMapPoint({
    required this.placeId,
    required this.latitude,
    required this.longitude,
    required this.buildingHeight,
    this.label,
  });

  final String placeId;
  final double latitude;
  final double longitude;
  final double buildingHeight;

  /// Tells apart pins that share one place, such as the two hostel areas.
  final String? label;

  AppEntry get place => campusPlaces.firstWhere((entry) => entry.id == placeId);
  String get title => label ?? place.title;
}

bool hasMapPin(String placeId) =>
    campusMapPoints.any((point) => point.placeId == placeId);

const campusMapCenter = MapCoordinate(26.88568, 81.05817);

/// Only places found on a public map are pinned. Positions were read from
/// Google Maps on 23 Dec 2026; the stadium, dental building and radio station
/// also match building outlines in OpenStreetMap. Not found on either, so
/// deliberately not pinned: library, gym, AI and robotics labs, student mall,
/// transport and incubation centre.
const campusMapPoints = <CampusMapPoint>[
  CampusMapPoint(
    placeId: 'place-stadium',
    latitude: 26.88384,
    longitude: 81.05866,
    buildingHeight: 20,
  ),
  CampusMapPoint(
    placeId: 'place-auditorium',
    latitude: 26.88535,
    longitude: 81.05878,
    buildingHeight: 28,
  ),
  CampusMapPoint(
    placeId: 'place-dental',
    latitude: 26.88806,
    longitude: 81.05769,
    buildingHeight: 30,
  ),
  CampusMapPoint(
    placeId: 'place-radio',
    latitude: 26.88772,
    longitude: 81.05793,
    buildingHeight: 18,
  ),
  CampusMapPoint(
    placeId: 'place-bank',
    latitude: 26.88468,
    longitude: 81.05843,
    buildingHeight: 18,
  ),
  CampusMapPoint(
    placeId: 'place-hostel',
    label: 'Girls hostels',
    latitude: 26.88658,
    longitude: 81.05825,
    buildingHeight: 32,
  ),
  CampusMapPoint(
    placeId: 'place-hostel',
    label: 'Boys hostels',
    latitude: 26.88250,
    longitude: 81.05901,
    buildingHeight: 32,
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
