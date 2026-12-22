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

  static Future<String?> loadStudyTasks() async {
    try {
      return await _channel.invokeMethod<String>('loadStudyTasks');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<void> saveStudyTasks(String encodedTasks) async {
    try {
      await _channel.invokeMethod<void>('saveStudyTasks', <String, Object>{
        'tasks': encodedTasks,
      });
    } on MissingPluginException {
      // Other Flutter targets keep planner changes for the current session.
    } on PlatformException {
      // Keep the planner usable if device storage is unavailable.
    }
  }

  static Future<String?> loadAttendance() async {
    try {
      return await _channel.invokeMethod<String>('loadAttendance');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<void> saveAttendance(String encodedAttendance) async {
    try {
      await _channel.invokeMethod<void>('saveAttendance', <String, Object>{
        'attendance': encodedAttendance,
      });
    } on MissingPluginException {
      // Other Flutter targets keep tracker changes for the current session.
    } on PlatformException {
      // Keep the tracker usable if device storage is unavailable.
    }
  }

  static Future<String?> loadPreferences() async {
    try {
      return await _channel.invokeMethod<String>('loadPreferences');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<void> savePreferences(String encoded) async {
    try {
      await _channel.invokeMethod<void>('savePreferences', <String, Object>{
        'preferences': encoded,
      });
    } on MissingPluginException {
      // Other Flutter targets keep preferences for the current session.
    } on PlatformException {
      // Preferences still apply until the app closes.
    }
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
}
