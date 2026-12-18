import 'package:flutter/services.dart';

class PlatformBridge {
  static const MethodChannel _channel = MethodChannel('bbdu_one/native');
  static const EventChannel _locationEvents = EventChannel('bbdu_one/location');

  static Future<List<String>> loadSavedIds() async {
    try {
      final ids = await _channel.invokeListMethod<String>('loadSavedIds');
      return ids ?? <String>[];
    } on MissingPluginException {
      return <String>[];
    } on PlatformException {
      return <String>[];
    }
  }

  static Future<void> saveIds(Iterable<String> ids) async {
    try {
      await _channel.invokeMethod<void>('saveIds', <String, Object>{
        'ids': ids.toList(),
      });
    } on MissingPluginException {
      // Other Flutter targets keep saved items for the current app session.
    } on PlatformException {
      // Keep the UI usable if device storage is unavailable.
    }
  }

  static Future<void> openUrl(String url) async {
    await _channel.invokeMethod<void>('openUrl', <String, Object>{'url': url});
  }

  static Future<void> openNavigation({
    required double latitude,
    required double longitude,
    required String place,
  }) async {
    await _channel.invokeMethod<void>('openNavigation', <String, Object>{
      'latitude': latitude,
      'longitude': longitude,
      'place': place,
    });
  }

  static Future<bool> requestLocationPermission() async {
    final granted = await _channel.invokeMethod<bool>(
      'requestLocationPermission',
    );
    return granted ?? false;
  }

  static Future<Map<String, double>?> getCurrentLocation() async {
    final result = await _channel.invokeMapMethod<String, double>(
      'getCurrentLocation',
    );
    return result;
  }

  static Stream<Map<String, double>> get locationUpdates =>
      _locationEvents.receiveBroadcastStream().map((event) {
        final values = Map<Object?, Object?>.from(
          event as Map<Object?, Object?>,
        );
        return values.map(
          (key, value) => MapEntry(key.toString(), (value as num).toDouble()),
        );
      });

  static Future<void> exportSampleReceipt({
    required String receiptId,
    required String studentName,
    required String program,
    required String description,
    required String amount,
    required String paidOn,
  }) async {
    await _channel.invokeMethod<void>('exportReceipt', <String, Object>{
      'receiptId': receiptId,
      'studentName': studentName,
      'program': program,
      'description': description,
      'amount': amount,
      'paidOn': paidOn,
    });
  }

  static Future<void> callNumber(String phone) async {
    await _channel.invokeMethod<void>('callNumber', <String, Object>{
      'phone': phone,
    });
  }

  static Future<void> emailAddress(String email) async {
    await _channel.invokeMethod<void>('emailAddress', <String, Object>{
      'email': email,
    });
  }
}
