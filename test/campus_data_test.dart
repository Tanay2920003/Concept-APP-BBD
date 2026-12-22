import 'dart:convert';

import 'package:bbdu_one/data/campus_locations.dart';
import 'package:bbdu_one/data/demo_student.dart';
import 'package:bbdu_one/data/library_info.dart';
import 'package:bbdu_one/data/student_qr.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reads a code back the way a scanner does: format, unmask, check, decode.
String readQr(StudentQr qr) {
  const size = StudentQr.size;
  int bits(Iterable<(int, int)> cells) => cells.fold(
    0,
    (value, cell) => value << 1 | (qr.isDark(cell.$1, cell.$2) ? 1 : 0),
  );
  // Both format copies, most significant bit first: medium, mask 0.
  expect(
    bits([
      for (var x = 0; x < 6; x++) (x, 8),
      (7, 8),
      (8, 8),
      (8, 7),
      for (var y = 5; y >= 0; y--) (8, y),
    ]),
    0x5412,
  );
  expect(
    bits([
      for (var y = size - 1; y > size - 8; y--) (8, y),
      for (var x = size - 8; x < size; x++) (x, 8),
    ]),
    0x5412,
  );

  final read = <int>[];
  var up = true;
  for (final right in [28, 26, 24, 22, 20, 18, 16, 14, 12, 10, 8, 5, 3, 1]) {
    for (var i = 0; i < size; i++) {
      final y = up ? size - 1 - i : i;
      for (final x in [right, right - 1]) {
        if (qr.isFixed(x, y)) continue;
        read.add((qr.isDark(x, y) ? 1 : 0) ^ ((x + y) % 2 == 0 ? 1 : 0));
      }
    }
    up = !up;
  }
  expect(read, hasLength(70 * 8 + 7));
  int take(int start, int count) =>
      read.skip(start).take(count).fold(0, (v, bit) => v << 1 | bit);
  final words = [for (var i = 0; i < 70; i++) take(i * 8, 8)];

  // Every Reed-Solomon syndrome of an undamaged code is zero.
  int times(int a, int b) {
    var result = 0;
    for (; b > 0; b >>= 1) {
      if (b.isOdd) result ^= a;
      a <<= 1;
      if (a > 255) a ^= 0x11D;
    }
    return result;
  }

  var root = 1;
  for (var i = 0; i < 26; i++) {
    expect(words.fold(0, (sum, word) => times(sum, root) ^ word), 0);
    root = times(root, 2);
  }
  expect(take(0, 4), 4);
  return utf8.decode([
    for (var i = 0; i < take(4, 8); i++) take(12 + i * 8, 8),
  ]);
}

void main() {
  test('each student has their own readable QR code', () {
    for (final id in [demoStudent.enrollmentId, 'BBDU-DEMO-2025-1043', 'A']) {
      expect(readQr(StudentQr(id)), id);
    }
    expect(() => StudentQr('x' * 43), throwsArgumentError);
    expect(readQr(StudentQr('x' * 42)), 'x' * 42);
  });

  test('library hours follow weekdays and the 2nd and 5th Saturday', () {
    expect(libraryStatus(DateTime(2026, 12, 23, 10)).open, isTrue);
    expect(
      libraryStatus(DateTime(2026, 12, 23, 8, 59)).message,
      'Opens today at 9 AM',
    );
    // The 26th is a fourth Saturday, so Friday evening waits for Monday.
    expect(
      libraryStatus(DateTime(2026, 12, 25, 17)).message,
      'Closed now. Opens on Mon at 9 AM',
    );
    expect(libraryOpensOn(DateTime(2026, 12, 12)), isTrue);
    expect(libraryOpensOn(DateTime(2026, 8, 29)), isTrue);
    expect(libraryOpensOn(DateTime(2026, 12, 27)), isFalse);
  });

  test('map pins name real places close to campus', () {
    expect(
      campusMapPoints.map((point) => point.title).toSet(),
      hasLength(campusMapPoints.length),
    );
    for (final point in campusMapPoints) {
      final spot = MapCoordinate(point.latitude, point.longitude);
      expect(spot.distanceTo(campusMapCenter), lessThan(450));
    }
    expect(hasMapPin('place-library'), isFalse);
  });
}
