import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xonxy/core/services/purchase_history.dart';
import 'package:xonxy/features/tools/purchase_history_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('riwayat tersimpan dan terbaca kembali', () async {
    await PurchaseHistoryStore.upsert(const PurchaseEntry(
      id: 'o1',
      kind: 'nokos',
      title: 'whatsapp',
      number: '6285136386811',
      status: 'pending',
      price: '4040',
      createdAt: 1000,
    ));
    final list = await PurchaseHistoryStore.load('nokos');
    expect(list.length, 1);
    expect(list.first.number, '6285136386811');
    expect(list.first.otpReady, isFalse);
  });

  test('upsert id sama memperbarui OTP tanpa duplikat', () async {
    await PurchaseHistoryStore.upsert(const PurchaseEntry(
        id: 'o1',
        kind: 'nokos',
        number: '6281',
        status: 'pending',
        createdAt: 1));
    await PurchaseHistoryStore.upsert(const PurchaseEntry(
        id: 'o1',
        kind: 'nokos',
        number: '6281',
        otp: '123456',
        status: 'success',
        createdAt: 2));
    final list = await PurchaseHistoryStore.load('nokos');
    expect(list.length, 1);
    expect(list.first.otp, '123456');
    expect(list.first.otpReady, isTrue);
    expect(list.first.status, 'success');
  });

  test('jenis nokos dan smm terpisah', () async {
    await PurchaseHistoryStore.upsert(const PurchaseEntry(
        id: 'n1', kind: 'nokos', number: '6281', createdAt: 1));
    await PurchaseHistoryStore.upsert(const PurchaseEntry(
        id: 's1',
        kind: 'smm',
        title: 'IG Likes',
        target: 'https://ig.com/p/1',
        quantity: '100',
        createdAt: 2));
    expect((await PurchaseHistoryStore.load('nokos')).length, 1);
    final smm = await PurchaseHistoryStore.load('smm');
    expect(smm.length, 1);
    expect(smm.first.target, 'https://ig.com/p/1');
    expect(smm.first.quantity, '100');
  });

  test('hapus entri dan bersihkan semua', () async {
    await PurchaseHistoryStore.upsert(
        const PurchaseEntry(id: 'a', kind: 'nokos', createdAt: 1));
    await PurchaseHistoryStore.upsert(
        const PurchaseEntry(id: 'b', kind: 'nokos', createdAt: 2));
    var list = await PurchaseHistoryStore.remove('nokos', 'a');
    expect(list.length, 1);
    list = await PurchaseHistoryStore.remove('nokos', 'b');
    expect(list, isEmpty);
  });

  test('urutan terbaru di atas', () async {
    await PurchaseHistoryStore.upsert(
        const PurchaseEntry(id: 'old', kind: 'nokos', createdAt: 100));
    await PurchaseHistoryStore.upsert(
        const PurchaseEntry(id: 'new', kind: 'nokos', createdAt: 900));
    final list = await PurchaseHistoryStore.load('nokos');
    expect(list.first.id, 'new');
  });

  testWidgets('PurchaseHistoryView menampilkan nomor & OTP + tombol salin',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    const entry = PurchaseEntry(
      id: 'o1',
      kind: 'nokos',
      title: 'whatsapp',
      number: '6285136386811',
      otp: '654321',
      status: 'success',
      price: '4040',
      note: 'Server 1',
      createdAt: 1700000000000,
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: PurchaseHistoryView(kind: 'nokos', entries: const [entry]),
        ),
      ),
    ));
    await tester.pump();

    expect(find.text('Riwayat Pembelian'), findsOneWidget);
    expect(find.text('6285136386811'), findsOneWidget);
    expect(find.text('654321'), findsOneWidget);
    expect(find.byIcon(Icons.copy_rounded), findsNWidgets(2));
  });
}
