import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:xonxy/core/services/app_update.dart';
import 'package:xonxy/app_version.dart';

void main() {
  test('compare numerik bukan urutan string', () {
    expect(XonxyAppUpdate.newerThan('1.10', '1.9'), isTrue);
    expect(XonxyAppUpdate.newerThan('1.3.1', '1.3.0'), isTrue);
    expect(XonxyAppUpdate.newerThan('1.3', '1.3.0'), isFalse);
  });

  test('API 1.2 dan APK 1.3 atau lebih baru tidak ada notifikasi', () {
    expect(XonxyAppUpdate.newerThan('1.2', '1.3'), isFalse);
    expect(XonxyAppUpdate.newerThan('1.2', '1.4'), isFalse);
    expect(XonxyAppUpdate.newerThan('1.2', '1.2.0'), isFalse);
  });

  test('API baru hanya mengingatkan versi lama', () {
    expect(XonxyAppUpdate.newerThan('1.3', '1.2'), isTrue);
    expect(XonxyAppUpdate.newerThan('1.2', '1.0'), isTrue);
    expect(XonxyAppUpdate.newerThan('1.3', '1.3'), isFalse);
  });

  test('versi lib dan metadata APK dipilih yang paling tinggi', () {
    expect(XonxyAppUpdate.effectiveInstalledVersion('1.3', '1.2'), '1.3');
    expect(XonxyAppUpdate.effectiveInstalledVersion('1.2', '1.3'), '1.3');
    expect(XonxyAppUpdate.effectiveInstalledVersion('1.3', '1.3'), '1.3');
  });

  test('versi dalam lib harus sesuai dengan pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*(\d+\.\d+\.\d+)\+(\d+)', multiLine: true).firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec.yaml harus punya version: 1.0.0+2');
    expect(match!.group(1), XonxyAppVersion.current);
    expect(int.parse(match.group(2)!), XonxyAppVersion.buildNumber);
  });
}
