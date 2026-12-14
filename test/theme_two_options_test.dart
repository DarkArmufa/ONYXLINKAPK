import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xonxy/core/theme/app_theme.dart';
import 'package:xonxy/core/theme/comic_theme.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('tiga tema resmi tersedia', () {
    expect(AppThemes.all.length, 3);
    expect(AppThemes.all.map((e) => e.id).toList(), [
      'MODERN_RAMADHAN_2026',
      'MODERN_CRIMSON_2026',
      'MODERN_KONOHA_2026',
    ]);
    expect(AppThemeController.defaultTheme.id, 'MODERN_RAMADHAN_2026');
  });

  test('byId memetakan id lama ke tema hijau', () {
    expect(AppThemes.byId('RAMADAN_EMERALD_2026').id, 'MODERN_RAMADHAN_2026');
    expect(AppThemes.byId('COMIC_POP_2026').id, 'MODERN_RAMADHAN_2026');
    expect(AppThemes.byId('MODERN_CRIMSON_2026').id, 'MODERN_CRIMSON_2026');
    expect(AppThemes.byId('MODERN_KONOHA_2026').id, 'MODERN_KONOHA_2026');
  });

  test('semua tema punya kontras teks yang aman', () {
    for (final t in AppThemes.mainCollection) {
      expect(t.brightness, Brightness.dark);
      expect(_contrast(t.text, t.card), greaterThan(7));
      expect(_contrast(t.text, t.background), greaterThan(7));
      expect(_contrast(t.primary, t.background), greaterThan(3));
    }
    // hijau dominan pada tema emerald
    expect(AppThemes.ramadhanModern.primary.g,
        greaterThan(AppThemes.ramadhanModern.primary.r));
    // merah dominan pada tema crimson
    expect(AppThemes.crimsonNoir.primary.r,
        greaterThan(AppThemes.crimsonNoir.primary.g));
    // oranye dominan pada tema Konoha
    expect(AppThemes.konohaModern.primary.r,
        greaterThan(AppThemes.konohaModern.primary.b));
  });

  test('comicBox memakai permukaan tema gelap modern', () {
    AppThemeController.instance.value = AppThemes.ramadhanModern;
    final green = comicBox(bg: kComicCream);
    expect(green.gradient!.colors.first.computeLuminance(), lessThan(0.25));
    expect(inkOnCard, Colors.white);

    AppThemeController.instance.value = AppThemes.crimsonNoir;
    final red = comicBox(bg: kComicCream);
    expect(red.gradient!.colors.first.computeLuminance(), lessThan(0.25));
  });

  test('ThemeData terbangun untuk semua tema', () {
    for (final p in AppThemes.mainCollection) {
      final data = AppThemeData.build(p);
      expect(data.brightness, p.brightness);
      expect(data.colorScheme.primary, p.primary);
      expect(data.pageTransitionsTheme, isNotNull);
    }
  });
}
