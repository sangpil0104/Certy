import 'dart:async';

import 'package:certy/services/cloud.dart';
import 'package:certy/store.dart';
import 'package:certy/wallet.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAccount extends CertyCloud {
  final rows = <String, Json>{};
  @override
  String? userId;
  bool offline = false, conflict = false;
  @override
  Future<void> initialize() async {}
  @override
  Stream<void> get changes => const Stream.empty();
  @override
  Future<Json?> read() async {
    if (offline) throw StateError('offline');
    return rows[userId];
  }

  @override
  Future<void> write(Json data) async {
    if (conflict) throw const CertyCloudConflict();
    rows[userId!] = data;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late WalletStore store;
  late FakeAccount auth;
  final sample = Wallet.sample(DateTime.utc(2026, 12, 15));
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    auth = FakeAccount();
    store = WalletStore(account: auth);
    await store.start();
  });
  tearDown(() => store.dispose());
  test('로컬, 계정, 예시 지갑 분리', () async {
    await store.save(sample, store.generation);
    auth.userId = 'account-a';
    await store.reload();
    expect(store.wallet.items, isEmpty);
    final cloudWallet = sample.remove('toeic');
    await store.save(cloudWallet, store.generation);
    store.preview(true);
    await store.save(const Wallet(), store.generation);
    store.preview(false);
    expect(store.wallet.items.length, cloudWallet.items.length);
    expect(auth.rows['account-a'], cloudWallet.toJson());
    auth.userId = null;
    await store.reload();
    expect(store.wallet.toJson(), sample.toJson());
  });
  test('계정이 바뀐 뒤에는 이전 편집 내용을 저장할 수 없음', () async {
    auth.userId = 'a';
    await store.reload();
    final gen = store.generation;
    auth.userId = 'b';
    await expectLater(store.save(sample, gen), throwsStateError);
    await store.reload();
    await expectLater(store.save(sample, gen), throwsStateError);
    expect(auth.rows, isEmpty);
  });
  test('다른 기기 수정 시 덮어쓰지 않고 실패를 알림', () async {
    auth.userId = 'a';
    await store.reload();
    auth.conflict = true;
    await expectLater(
      store.save(sample, store.generation),
      throwsA(isA<CertyCloudConflict>()),
    );
    expect(store.saving, isFalse);
    expect(store.wallet.records, isEmpty);
    expect(auth.rows, isEmpty);
  });
  test('서버 조회 오류를 빈 계정으로 간주하지 않음', () async {
    auth.userId = 'a';
    auth.offline = true;
    await store.reload();
    expect(store.unavailable, isTrue);
    await expectLater(store.save(sample, store.generation), throwsStateError);
    auth.offline = false;
    auth.rows['a'] = sample.toJson();
    await store.reload();
    expect(store.unavailable, isFalse);
    expect(store.wallet.toJson(), sample.toJson());
  });
  test('손상된 만료일을 무기한 자격으로 표시하지 않음', () {
    expect(
      () => Credential.fromJson({
        ...sample.records.first.toJson(),
        'expires': 'invalid',
      }),
      throwsFormatException,
    );
  });
}
