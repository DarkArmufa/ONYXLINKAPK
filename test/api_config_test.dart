import 'package:flutter_test/flutter_test.dart';
import 'package:xonxy/api_config.dart';

void main() {
  test('Config.json mengubah alamat API aktif', () {
    expect(applyConfigJson({
      'baseUrl': 'https://api.baru.dev',
      'apiBaseUrl': 'https://api.baru.dev',
    }), isTrue);
    expect(baseUrl, 'https://api.baru.dev');
    expect(apiBaseUrl, 'https://api.baru.dev');
  });

  test('Garis miring di akhir dibuang', () {
    applyConfigJson({'baseUrl': 'http://10.0.0.5:8080///'});
    expect(baseUrl, 'http://10.0.0.5:8080');
  });

  test('Alamat tidak valid diabaikan, nilai lama dipertahankan', () {
    applyConfigJson({'baseUrl': 'https://api.baru.dev'});
    final before = apiBaseUrl;
    expect(applyConfigJson({'baseUrl': 'ftp://salah'}), isFalse);
    expect(applyConfigJson({'baseUrl': ''}), isFalse);
    expect(applyConfigJson({'lain': 'x'}), isFalse);
    expect(apiBaseUrl, before);
  });

  test('Hanya apiBaseUrl diisi -> baseUrl ikut', () {
    applyConfigJson({'apiBaseUrl': 'https://satu-saja.dev'});
    expect(apiBaseUrl, 'https://satu-saja.dev');
    expect(baseUrl, 'https://satu-saja.dev');
  });

  test('Config.json GitHub dapat dijangkau (jaringan tersedia)', () async {
    await loadRemoteConfig(timeout: const Duration(seconds: 10));
    expect(apiBaseUrl.startsWith('http'), isTrue);
  }, skip: 'uji jaringan manual');
}
