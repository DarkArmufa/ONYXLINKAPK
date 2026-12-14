import 'package:flutter_test/flutter_test.dart';
import 'package:xonxy/core/services/xonxy_call_service.dart';
import 'package:xonxy/features/call/call_page.dart';

void main() {
  test('Sesi panggilan dibaca dari JSON signaling server', () {
    final session = XonxyCallSession.fromJson({
      'id': 'abc-123',
      'from': 'alice',
      'to': 'bob',
      'video': false,
      'state': 'ringing',
      'duration': 0,
    });

    expect(session.id, 'abc-123');
    expect(session.from, 'alice');
    expect(session.to, 'bob');
    expect(session.video, isFalse);
    expect(session.state, 'ringing');
  });

  test('Riwayat panggilan: masuk, keluar, dan tidak terjawab', () {
    final outgoing = XonxyCallLog.fromJson({
      'id': '1',
      'from': 'alice',
      'to': 'bob',
      'state': 'ended',
      'duration': 42,
      'createdAt': '2026-12-09T10:00:00.000Z',
      'outgoing': true,
    }, 'alice');
    expect(outgoing.name, 'bob');
    expect(outgoing.outgoing, isTrue);
    expect(outgoing.missed, isFalse);
    expect(outgoing.duration, 42);

    final incomingMissed = XonxyCallLog.fromJson({
      'id': '2',
      'from': 'carol',
      'to': 'alice',
      'state': 'missed',
      'duration': 0,
      'createdAt': '2026-12-09T11:30:00.000Z',
    }, 'alice');
    expect(incomingMissed.name, 'carol');
    expect(incomingMissed.outgoing, isFalse);
    expect(incomingMissed.missed, isTrue);

    final rejected = XonxyCallLog.fromJson({
      'id': '3',
      'from': 'dave',
      'to': 'alice',
      'state': 'rejected',
    }, 'alice');
    expect(rejected.missed, isTrue);
  });

  test('Durasi panggilan diformat seperti telepon', () {
    expect(formatCallDuration(0), '');
    expect(formatCallDuration(9), '9s');
    expect(formatCallDuration(65), '1:05');
    expect(formatCallDuration(3725), '62:05');
  });
}
