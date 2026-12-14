import 'package:flutter_test/flutter_test.dart';
import 'package:xonxy/core/utils/error_text.dart';

void main() {
  group('humanizeHttpError', () {
    test('menerjemahkan pesan generic status code 400', () {
      final out = humanizeHttpError('Request failed with status code 400');
      expect(out.contains('status code'), isFalse);
      expect(out.contains('400'), isFalse);
      expect(out.isNotEmpty, isTrue);
    });

    test('menerjemahkan 401 / 402 / 429 / 503', () {
      expect(humanizeHttpError('Request failed with status code 401'),
          contains('login'));
      expect(humanizeHttpError('Request failed with status code 402'),
          contains('Saldo'));
      expect(humanizeHttpError('Request failed with status code 429'),
          contains('Tunggu'));
      expect(humanizeHttpError('Request failed with status code 503'),
          contains('Server'));
    });

    test('menerjemahkan error koneksi', () {
      expect(humanizeHttpError('SocketException: Connection refused'),
          contains('Tidak dapat terhubung'));
      expect(humanizeHttpError('TimeoutException after 0:00:20'),
          contains('terlalu lama'));
    });

    test('meneruskan pesan backend yang sudah ramah', () {
      const msg = 'Saldo X-ONXY tidak cukup untuk harga Rp4.040';
      expect(humanizeHttpError(msg), msg);
      expect(humanizeSmmError(msg), msg);
      expect(humanizeNokosError(msg), msg);
    });

    test('string kosong memberi fallback', () {
      expect(humanizeHttpError('   '), contains('kesalahan'));
    });
  });
}