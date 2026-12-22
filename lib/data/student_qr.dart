import 'dart:convert';

/// A version 3 QR code (29 x 29, medium error correction) in byte mode.
///
/// Each student's code carries only their own enrolment number, so no two
/// students share one. Written here so the app needs no extra package.
class StudentQr {
  StudentQr(String text) {
    final data = utf8.encode(text);
    if (data.length > _dataCodewords - 2) {
      throw ArgumentError.value(text, 'text', 'Longer than 42 bytes');
    }
    _drawFixedPatterns();
    _drawCodewords(_withErrorCorrection(_encode(data)));
  }

  static const size = 29;
  static const _dataCodewords = 44;
  static const _errorCodewords = 26;

  final _dark = List.generate(size, (_) => List.filled(size, false));
  final _fixed = List.generate(size, (_) => List.filled(size, false));

  bool isDark(int x, int y) => _dark[y][x];

  /// Finder, timing, alignment and format modules, which hold no data.
  bool isFixed(int x, int y) => _fixed[y][x];

  static List<int> _encode(List<int> data) {
    // Mode 0100, 8-bit length, the bytes, then a 0000 terminator. The 4-bit
    // mode shifts everything by half a byte.
    final nibbles = <int>[
      4,
      data.length >> 4,
      data.length & 15,
      for (final byte in data) ...[byte >> 4, byte & 15],
      0,
    ];
    final words = <int>[
      for (var i = 0; i < nibbles.length; i += 2)
        nibbles[i] << 4 | nibbles[i + 1],
    ];
    for (var pad = 0xEC; words.length < _dataCodewords; pad ^= 0xEC ^ 0x11) {
      words.add(pad);
    }
    return words;
  }

  static int _multiply(int a, int b) {
    var product = 0;
    for (var bit = 7; bit >= 0; bit--) {
      product = product << 1 ^ (product >> 7) * 0x11D;
      product ^= (b >> bit & 1) * a;
    }
    return product;
  }

  static List<int> _withErrorCorrection(List<int> data) {
    final divisor = List.filled(_errorCodewords, 0)..last = 1;
    var root = 1;
    for (var i = 0; i < _errorCodewords; i++) {
      for (var j = 0; j < _errorCodewords; j++) {
        divisor[j] = _multiply(divisor[j], root);
        if (j + 1 < _errorCodewords) divisor[j] ^= divisor[j + 1];
      }
      root = _multiply(root, 2);
    }
    final remainder = List.filled(_errorCodewords, 0, growable: true);
    for (final byte in data) {
      final factor = byte ^ remainder.removeAt(0);
      remainder.add(0);
      for (var i = 0; i < _errorCodewords; i++) {
        remainder[i] ^= _multiply(divisor[i], factor);
      }
    }
    return [...data, ...remainder];
  }

  void _set(int x, int y, bool dark) {
    if (x < 0 || y < 0 || x >= size || y >= size) return;
    _dark[y][x] = dark;
    _fixed[y][x] = true;
  }

  void _drawFixedPatterns() {
    for (var i = 0; i < size; i++) {
      _set(6, i, i.isEven);
      _set(i, 6, i.isEven);
    }
    int ring(int dx, int dy) => dx.abs() > dy.abs() ? dx.abs() : dy.abs();
    for (final (cx, cy) in const [(3, 3), (size - 4, 3), (3, size - 4)]) {
      for (var dy = -4; dy <= 4; dy++) {
        for (var dx = -4; dx <= 4; dx++) {
          _set(cx + dx, cy + dy, ring(dx, dy) != 2 && ring(dx, dy) != 4);
        }
      }
    }
    for (var dy = -2; dy <= 2; dy++) {
      for (var dx = -2; dx <= 2; dx++) {
        _set(22 + dx, 22 + dy, ring(dx, dy) != 1);
      }
    }
    // Format 101010000010010: medium correction, mask 0.
    const format = 0x5412;
    bool bit(int i) => format >> i & 1 == 1;
    for (var i = 0; i < 6; i++) {
      _set(8, i, bit(i));
    }
    _set(8, 7, bit(6));
    _set(8, 8, bit(7));
    _set(7, 8, bit(8));
    for (var i = 9; i < 15; i++) {
      _set(14 - i, 8, bit(i));
    }
    for (var i = 0; i < 8; i++) {
      _set(size - 1 - i, 8, bit(i));
    }
    for (var i = 8; i < 15; i++) {
      _set(8, size - 15 + i, bit(i));
    }
    _set(8, size - 8, true);
  }

  void _drawCodewords(List<int> words) {
    var index = 0;
    for (var right = size - 1; right >= 1; right -= 2) {
      if (right == 6) right = 5;
      final upward = (right + 1) & 2 == 0;
      for (var step = 0; step < size; step++) {
        final y = upward ? size - 1 - step : step;
        for (final x in [right, right - 1]) {
          if (_fixed[y][x]) continue;
          final value =
              index < words.length * 8 &&
              words[index >> 3] >> (7 - (index & 7)) & 1 == 1;
          index++;
          _dark[y][x] = value != (x + y).isEven;
        }
      }
    }
  }
}
