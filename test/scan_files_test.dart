import 'dart:async';
import 'dart:io';

import 'package:certy/services/scan.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// XFile(path) on the VM checks File.length(). Keep that check in the
// production path without creating fixtures or opening the user's files.
class _Input extends Fake implements File {
  _Input(this.path, this.bytes);
  @override
  final String path;
  final int bytes;

  @override
  Future<int> length() async => bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const picker = MethodChannel('plugins.flutter.io/file_selector');
  const scanner = MethodChannel('app.certy/scan');
  const maxBytes = 15 * 1024 * 1024;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final picks = <MethodCall>[];
  final scans = <MethodCall>[];
  final progress = <(int, int)>[];
  final lengths = <String, int>{};
  late FutureOr<String?> Function(String) recognize;
  late bool cancelled;

  setUp(() {
    picks.clear();
    scans.clear();
    progress.clear();
    lengths.clear();
    cancelled = false;
    recognize = (_) => 'SQLD';
    messenger.setMockMethodCallHandler(scanner, (call) async {
      scans.add(call);
      return await recognize(call.arguments['path'] as String);
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(picker, null);
    messenger.setMockMethodCallHandler(scanner, null);
  });

  Future<BatchScan?> run(
    List<String>? paths, {
    void Function()? onPick,
    void Function(int)? onDone,
  }) {
    messenger.setMockMethodCallHandler(picker, (call) async {
      picks.add(call);
      onPick?.call();
      return paths;
    });
    return IOOverrides.runZoned(
      () => scanCertificates(
        cancelled: () => cancelled,
        onProgress: (done, total) {
          progress.add((done, total));
          onDone?.call(done);
        },
      ),
      createFile: (path) => _Input(path, lengths[path] ?? 200),
    );
  }

  test('PDF와 사진 여러 장의 인식 결과를 파일 순서대로 모은다', () async {
    recognize = (path) => switch (path) {
      'table.PDF' => '컴활 1급 취득일 2025.03.01\n워드프로세서 취득일 2024.05.02',
      'sql.png' => 'SQL 개발자\n자격번호 SQLD-0022',
      'history.JPG' => '한능검 2급',
      _ => 'TOEIC 865점\n시험일 2025.09.10',
    };
    final batch = (await run([
      'table.PDF',
      'sql.png',
      'history.JPG',
      'score.pdf',
    ]))!;
    expect(picks.single.method, 'openFile');
    expect(picks.single.arguments['multiple'], isTrue);
    final types = picks.single.arguments['acceptedTypeGroups'].single;
    expect(types['extensions'], unorderedEquals(['jpg', 'jpeg', 'png', 'pdf']));
    expect(scans.map((call) => call.method), everyElement('recognize'));
    expect(scans.map((call) => call.arguments), [
      {'path': 'table.PDF', 'pdf': true},
      {'path': 'sql.png', 'pdf': false},
      {'path': 'history.JPG', 'pdf': false},
      {'path': 'score.pdf', 'pdf': true},
    ]);
    expect(batch.failedFiles, 0);
    expect(batch.records.map((r) => r.name), [
      '컴퓨터활용능력',
      '워드프로세서',
      'SQLD',
      '한국사능력검정시험',
      'TOEIC',
    ]);
    expect(batch.records.first.acquired, DateTime.utc(2025, 3, 1));
    expect(batch.records[2].number, 'SQLD-0022');
    expect(batch.records.last.grade, '865점');
    expect(progress, [for (var i = 0; i <= 4; i++) (i, 4)]);
    expect(batch.records.clear, throwsUnsupportedError);
  });

  test('일부 파일을 읽지 못해도 이전과 다음 파일의 결과를 유지한다', () async {
    lengths['large.pdf'] = maxBytes + 1;
    recognize = (path) => switch (path) {
      'front.jpeg' => '한능검 1급',
      'locked.pdf' => throw PlatformException(code: 'locked'),
      'blank.png' => null,
      'text.pdf' => 'SQLD'.padRight(100001),
      'roster.jpg' => '성명\t자격명\t취득일\n가상인\t전기기사\t2021.04.12',
      _ => 'SQLD',
    };
    final batch = (await run([
      'front.jpeg',
      'locked.pdf',
      'blank.png',
      'large.pdf',
      'unsupported.txt',
      'text.pdf',
      'roster.jpg',
      'back.jpg',
    ]))!;
    expect(batch.failedFiles, 6);
    expect(batch.records.map((r) => r.name), ['한국사능력검정시험', 'SQLD']);
    expect(scans.map((call) => call.arguments['path']), [
      'front.jpeg',
      'locked.pdf',
      'blank.png',
      'text.pdf',
      'roster.jpg',
      'back.jpg',
    ]);
    expect(progress, [for (var i = 0; i <= 8; i++) (i, 8)]);
  });

  test('10개, 15MiB, 10만 자 경곗값까지 포함한다', () async {
    lengths['0.pdf'] = maxBytes;
    recognize = (path) => path == '0.pdf' ? 'SQLD'.padRight(100000) : '컴활';
    final batch = (await run(List.generate(10, (i) => '$i.pdf')))!;
    expect(batch.records, hasLength(10));
    expect(batch.failedFiles, 0);
    expect(progress.last, (10, 10));
  });

  test('여러 파일의 결과가 50건을 넘으면 일부만 저장하지 않고 안내한다', () async {
    recognize = (_) => List.filled(26, '컴활').join('\n');
    await expectLater(
      run(['one.pdf', 'two.pdf', 'three.pdf']),
      throwsA(
        isA<ScanException>().having(
          (e) => e.message,
          'message',
          contains('50건'),
        ),
      ),
    );
    expect(scans, hasLength(2));
  });

  test('한 장의 크기가 제한을 넘으면 이유를 구체적으로 안내한다', () async {
    lengths['huge.pdf'] = maxBytes + 1;
    await expectLater(
      run(['huge.pdf']),
      throwsA(
        isA<ScanException>().having(
          (e) => e.message,
          'message',
          contains('15MB'),
        ),
      ),
    );
    expect(scans, isEmpty);
  });

  test('11개를 선택하면 인식과 진행률 표시 전에 안내한다', () async {
    await expectLater(
      run(List.generate(11, (i) => '$i.jpg')),
      throwsA(
        isA<ScanException>().having(
          (e) => e.message,
          'message',
          contains('10개'),
        ),
      ),
    );
    expect(scans, isEmpty);
    expect(progress, isEmpty);
  });

  test('선택기 오류는 읽기 실패나 취소와 구분한다', () async {
    await expectLater(
      run([], onPick: () => throw PlatformException(code: 'unavailable')),
      throwsA(
        isA<ScanException>().having(
          (e) => e.message,
          'message',
          contains('선택'),
        ),
      ),
    );
    expect(scans, isEmpty);
    expect(progress, isEmpty);
    recognize = (_) => '';
    final failed = (await run(['blank.png']))!;
    expect(failed.records, isEmpty);
    expect(failed.failedFiles, 1);
    expect(progress, [(0, 1), (1, 1)]);
  });

  test('선택 전이나 선택기에서 취소하면 OCR을 시작하지 않는다', () async {
    cancelled = true;
    expect(await run(['unused.jpg']), isNull);
    expect(picks, isEmpty);
    cancelled = false;
    expect(await run(null), isNull);
    expect(await run([]), isNull);
    expect(await run(['unused.jpg'], onPick: () => cancelled = true), isNull);
    expect(scans, isEmpty);
    expect(progress, isEmpty);
  });

  test('인식 도중 취소하면 이전 결과와 뒤늦게 도착한 응답을 모두 버린다', () async {
    final entered = Completer<void>();
    final pending = Completer<String>();
    recognize = (path) {
      if (path != 'second.pdf') return '컴활';
      entered.complete();
      return pending.future;
    };
    final task = run(['first.png', 'second.pdf', 'third.jpeg']);
    await entered.future.timeout(const Duration(seconds: 3));
    expect(scans, hasLength(2));
    cancelled = true;
    pending.complete('SQLD');
    expect(await task, isNull);
    expect(scans, hasLength(2));
    expect(progress, [(0, 3), (1, 3)]);
  });

  test('마지막 진행률 알림에서 취소해도 결과를 넘기지 않는다', () async {
    final batch = await run(['last.jpg'], onDone: (n) => cancelled = n == 1);
    expect(batch, isNull);
    expect(progress, [(0, 1), (1, 1)]);
  });
}
