import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:xonxy/core/theme/app_theme.dart';

void main() {
  test('BGM mengikuti tema: Ramadhan → Maher, Konoha → Naruto', () {
    expect(AppThemes.soundtrackFor(AppThemes.ramadhanModern.id), 'music/maher.mp3');
    expect(AppThemes.soundtrackFor(AppThemes.konohaModern.id), 'music/naruto.mp3');
    expect(AppThemes.soundtrackFor(AppThemes.crimsonNoir.id), 'music/maher.mp3');
  });

  test('Dua trek berbeda dan tersedia di assets/music', () {
    final maher = File('assets/music/maher.mp3');
    final naruto = File('assets/music/naruto.mp3');
    expect(maher.existsSync(), isTrue);
    expect(naruto.existsSync(), isTrue);
    expect(maher.lengthSync(), greaterThan(100000));
    expect(naruto.lengthSync(), greaterThan(100000));
    expect(maher.lengthSync(), isNot(naruto.lengthSync()));
  });
}
