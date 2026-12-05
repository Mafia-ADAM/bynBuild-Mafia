import 'dart:ui';

/// سبرايت بكسل جاهز للرسم (صورة عادية + صورة بيضاء عند الإصابة).
class PixelSprite {
  final Picture normal;
  final Picture flash;
  final int w;
  final int h;

  PixelSprite(this.normal, this.flash, this.w, this.h);
}

/// كل صف هو نصف السبرايت فقط، ويتم عكسه تلقائيًا لتكوين الشكل المتماثل.
PixelSprite _build(List<String> half, Map<String, Color> pal) {
  final rows = <String>[];
  for (final r in half) {
    rows.add(r + r.split('').reversed.join());
  }

  Picture record(bool flash) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..isAntiAlias = false;
    for (int y = 0; y < rows.length; y++) {
      final row = rows[y];
      for (int x = 0; x < row.length; x++) {
        final ch = row[x];
        if (ch == '.') continue;
        final col = pal[ch];
        if (col == null) continue;
        paint.color = flash ? const Color(0xFFFFFFFF) : col;
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), 1.0, 1.0),
          paint,
        );
      }
    }
    return recorder.endRecording();
  }

  return PixelSprite(record(false), record(true), rows[0].length, rows.length);
}

const List<String> _playerRows = [
  '...kkk',
  '..khhh',
  '.khhhh',
  '.kssss',
  '.ksess',
  '..ksss',
  '..kbbb',
  '.kbbbb',
  '.sbbbb',
  '..kbbb',
  '..kllk',
  '..kkk.',
];

const List<String> _slimeRows = [
  '....kk',
  '..kkgg',
  '.kgggg',
  '.kgwkg',
  'kggggg',
  'kgggkk',
  'kggggg',
  '.kkggg',
  '...kkk',
];

const List<String> _batRows = [
  'kk....',
  'kppk.k',
  'kpppkk',
  '.kppkp',
  '..kkkr',
  '....kk',
];

const List<String> _bruteRows = [
  '...kkkk',
  '..koooo',
  '.kooooo',
  '.kooyyo',
  '.kooook',
  '.kowwwo',
  '.kooooo',
  'kbbbbbb',
  'kbbbbbb',
  'kbbbbbb',
  '.kbbbbk',
  '.kkk...',
];

const Map<String, Color> _playerPal = {
  'k': Color(0xFF1A1020),
  'h': Color(0xFFE8A33D),
  's': Color(0xFFF2C9A0),
  'e': Color(0xFF1A1020),
  'b': Color(0xFF3E7BE0),
  'l': Color(0xFF2B3A67),
};

const Map<String, Color> _slimePal = {
  'k': Color(0xFF1A1020),
  'g': Color(0xFF59C94B),
  'w': Color(0xFFFFFFFF),
};

const Map<String, Color> _batPal = {
  'k': Color(0xFF1A1020),
  'p': Color(0xFF8E4FD1),
  'r': Color(0xFFFF4D4D),
};

const Map<String, Color> _brutePal = {
  'k': Color(0xFF1A1020),
  'o': Color(0xFFD9534F),
  'b': Color(0xFF7A3B2E),
  'y': Color(0xFFFFE066),
  'w': Color(0xFFFFFFFF),
};

const Map<String, Color> _archerPal = {
  'k': Color(0xFF1A1020),
  'h': Color(0xFF2E9E57),
  's': Color(0xFFB7E3A0),
  'e': Color(0xFF1A1020),
  'b': Color(0xFF1F6B3C),
  'l': Color(0xFF14452A),
};

const Map<String, Color> _bossPal = {
  'k': Color(0xFF1A1020),
  'o': Color(0xFF8E44AD),
  'b': Color(0xFF4A235A),
  'y': Color(0xFFFF5252),
  'w': Color(0xFFFFFFFF),
};

class Sprites {
  final PixelSprite player;
  final PixelSprite slime;
  final PixelSprite bat;
  final PixelSprite brute;
  final PixelSprite archer;
  final PixelSprite boss;

  Sprites._(this.player, this.slime, this.bat, this.brute, this.archer, this.boss);

  factory Sprites.build() {
    return Sprites._(
      _build(_playerRows, _playerPal),
      _build(_slimeRows, _slimePal),
      _build(_batRows, _batPal),
      _build(_bruteRows, _brutePal),
      _build(_playerRows, _archerPal),
      _build(_bruteRows, _bossPal),
    );
  }
}
