import 'package:flutter_test/flutter_test.dart';
import 'package:xonxy/features/chat/story_grouping.dart';

void main() {
  test('Beberapa Story akun sama menjadi satu lingkaran', () {
    final result = groupStoriesByOwner([
      {'id': '1', 'username': 'Rani', 'time': '2026-10-20T09:00:00'},
      {'id': '2', 'username': 'budi', 'time': '2026-10-20T10:00:00'},
      {'id': '3', 'username': 'RANI', 'time': '2026-10-20T11:00:00'},
      {'id': '4', 'username': 'rani', 'time': '2026-10-20T12:00:00'},
    ]);
    expect(result.length, 2);
    expect(result.first.map((s) => s['id']).toList(), ['1', '3', '4']);
    expect(result.last.single['id'], '2');
  });

  test('Story baru ditambahkan pada grup lama, bukan grup baru', () {
    final items = <Map<String, dynamic>>[
      {'id': 'A', 'username': 'xonxy', 'time': '2026-10-20T09:00:00'},
    ];
    items.add({'id': 'B', 'username': 'xonxy', 'time': '2026-10-21T11:00:00'});
    final result = groupStoriesByOwner(items);
    expect(result.length, 1);
    expect(result.single.length, 2);
    expect(result.single.last['id'], 'B');
  });

  test('Tanpa username tidak digabung secara keliru', () {
    final result = groupStoriesByOwner([
      {'id': 'X', 'content': 'Satu'},
      {'id': 'Y', 'content': 'Dua'},
    ]);
    expect(result.length, 2);
  });
}
