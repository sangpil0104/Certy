import 'dart:io';
import 'dart:ui' as ui;
import 'package:certy/main.dart';
import 'package:certy/store.dart';
import 'package:certy/wallet.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (family, path) in [
      ('Pretendard', 'assets/fonts/PretendardVariable.ttf'),
      ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
    ]) {
      final f = FontLoader(family)..addFont(rootBundle.load(path));
      await f.load();
    }
  });
  Future<WalletStore> start(
    WidgetTester t,
    Size size, {
    bool sample = false,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.reset);
    FlutterSecureStorage.setMockInitialValues({});
    final store = WalletStore();
    await store.start();
    if (sample) await store.save(Wallet.sample(today()), store.generation);
    await t.pumpWidget(
      RepaintBoundary(
        key: const Key('screen'),
        child: CertyApp(store: store),
      ),
    );
    await t.pumpAndSettle();
    return store;
  }

  Future<void> capture(WidgetTester t, String tag) async {
    if (!const bool.fromEnvironment('PREVIEWS')) return;
    final box = t.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('screen')),
    );
    await t.runAsync(() async {
      final image = await box.toImage(pixelRatio: 1.25);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await Directory('docs/preview').create(recursive: true);
      await File(
        'docs/preview/$tag.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
  }

  Future<void> tap(WidgetTester t, String text) async {
    final button = find.text(text).last;
    await t.ensureVisible(button);
    await t.pumpAndSettle();
    await t.tap(button);
    await t.pumpAndSettle();
  }

  void expectRegistrationOptions({bool empty = false}) {
    Finder label(String text) => empty
        ? find.text(text)
        : find.descendant(of: find.byType(Dialog), matching: find.text(text));
    expect(label('직접 입력'), findsOneWidget);
    expect(label('기관 조회 · 일괄 등록'), findsOneWidget);
    expect(label('사진 · PDF에서 읽기'), findsOneWidget);
    expect(label('예시 지갑 둘러보기'), findsNothing);
    expect(label('빠른 등록'), findsNothing);
    for (final preset in catalog) {
      expect(label(preset.name), findsNothing);
    }
    if (empty) {
      expect(find.text('아직 등록한 자격증이 없어요'), findsOneWidget);
      expect(find.text('자격증 추가'), findsNothing);
    }
  }

  Finder input(String label) => find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.labelText == label,
  );

  void expectBlankForm(WidgetTester t) {
    expect(find.text('자격증 등록'), findsOneWidget);
    for (final field in ['자격증명 *', '등급 또는 점수', '발급기관', '자격번호', '발급 링크', '메모']) {
      expect(
        t.widget<TextField>(input(field)).controller!.text,
        isEmpty,
        reason: field,
      );
    }
  }

  Future<void> importText(WidgetTester t, String data) async {
    await tap(t, '목록 붙여넣기');
    await t.enterText(input('취득 내역'), data);
    await tap(t, '목록 확인하기');
  }

  const list =
      '컴퓨터활용능력 1급 취득일 2025.06.10 자격번호 TEST-1234\n'
      '정보처리기사 취득일 2024.05.09\n'
      '워드프로세서 취득일 2023.10.18';

  testWidgets('외부 조회 주소에 지갑이나 인증 정보를 붙이지 않는다', (t) async {
    final store = await start(t, const Size(390, 844), sample: true);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const launcher = MethodChannel('plugins.flutter.io/url_launcher');
    final links = <String>[];
    messenger.setMockMethodCallHandler(launcher, (call) async {
      links.add(call.arguments['url'] as String);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));
    final existing = store.wallet;
    await tap(t, '자격증 추가');
    await tap(t, '기관 조회 · 일괄 등록');
    await tap(t, '네이버 자격증');
    await tap(t, '공공 마이데이터');
    await tap(t, '발급기관별로 조회하기');
    for (final item in catalog) {
      await tap(t, item.name);
    }
    await tap(t, 'Q-Net');
    expect(links, [
      'https://license.nid.naver.com/',
      'https://www.mydata.go.kr/pc/intro/main.do',
      ...catalog.map((item) => item.url),
      'https://www.q-net.or.kr/qlf002.do?gId=&gSite=Q.&id=qlf00201',
    ]);
    expect(store.wallet, same(existing));
  });

  testWidgets('기관 목록 일괄 등록, 선택과 수정, 재등록 시 중복 제외', (t) async {
    final store = await start(t, const Size(390, 844));
    await tap(t, '기관 조회 · 일괄 등록');
    expect(find.text('네이버 자격증'), findsOneWidget);
    expect(find.text('공공 마이데이터'), findsOneWidget);
    expect(find.text('SQLD'), findsNothing);
    await capture(t, 'collect');
    await tap(t, '발급기관별로 조회하기');
    expect(find.text('SQLD'), findsOneWidget);
    expect(find.text('한국사능력검정시험'), findsOneWidget);
    await tap(t, '발급기관별로 조회하기');
    await importText(t, list);
    expect(find.text('3건 저장하기'), findsOneWidget);
    expect(find.textContaining('TEST-1234'), findsNothing);
    await tap(t, '워드프로세서');
    await capture(t, 'review');
    await t.tap(find.byTooltip('정보처리기사 정보 수정'));
    await t.pumpAndSettle();
    expect(find.text('가져올 정보 수정'), findsOneWidget);
    await t.enterText(input('자격번호'), 'TEST-5678');
    await tap(t, '수정 반영');
    expect(await store.readLocal(), isNull);
    await tap(t, '2건 저장하기');
    final saved = Wallet.fromJson((await store.readLocal())!).records;
    expect(saved.map((c) => c.name), ['컴퓨터활용능력', '정보처리기사']);
    expect(saved.first.grade, '1급');
    expect(saved.first.number, 'TEST-1234');
    expect(saved.last.link, contains('q-net.or.kr'));
    expect(saved.last.number, 'TEST-5678');
    expect(saved.last.noExpiry, isFalse);
    await tap(t, '자격증 추가');
    await tap(t, '기관 조회 · 일괄 등록');
    await importText(t, list);
    expect(find.text('중복 제외'), findsOneWidget);
    expect(find.textContaining('같은 이름이 있어요'), findsOneWidget);
    await tap(t, '1건 저장하기');
    expect(store.wallet.records.length, 3);
    expect(store.wallet.records.last.name, '워드프로세서');
  });

  testWidgets('좁은 화면에서 민감정보, 빈 입력, 날짜 오류 및 취소 처리', (t) async {
    final store = await start(t, const Size(320, 600));
    await tap(t, '기관 조회 · 일괄 등록');
    await importText(t, '인증코드 0000');
    expect(find.textContaining('로그인 정보를 제외'), findsOneWidget);
    await t.enterText(input('취득 내역'), '');
    await tap(t, '목록 확인하기');
    expect(find.textContaining('자격증명을 찾지 못했어요'), findsOneWidget);
    await t.enterText(input('취득 내역'), 'SQLD 취득일 2099.01.01');
    await tap(t, '목록 확인하기');
    expect(find.text('취득일을 확인해 주세요'), findsOneWidget);
    expect(
      t
          .widget<FilledButton>(find.widgetWithText(FilledButton, '0건 저장하기'))
          .onPressed,
      isNull,
    );
    await tap(t, '자료 더 가져오기');
    await importText(t, list);
    await t.tap(find.byTooltip('닫기').last);
    await t.pumpAndSettle();
    expect(await store.readLocal(), isNull);
    expect(store.wallet.records, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('다른 기관 자료를 이어 붙여도 수정 내용과 선택을 유지', (t) async {
    final store = await start(t, const Size(390, 844));
    await tap(t, '기관 조회 · 일괄 등록');
    await importText(t, '컴활 1급 취득일 2024.07.09\n워드프로세서');
    await tap(t, '워드프로세서');
    await t.tap(find.byTooltip('컴퓨터활용능력 정보 수정'));
    await t.pumpAndSettle();
    await t.enterText(input('등급 또는 점수'), '2급');
    await tap(t, '수정 반영');
    await tap(t, '자료 더 가져오기');
    await tap(t, '기존 2건 검토로 돌아가기');
    expect(find.text('1건 저장하기'), findsOneWidget);
    await tap(t, '자료 더 가져오기');
    await importText(t, '한능검 1급\nSQLD\n컴활 2급 취득일 2024.07.09');
    expect(find.text('중복 제외'), findsOneWidget);
    expect(await store.readLocal(), isNull);
    await tap(t, '3건 저장하기');
    expect(store.wallet.records.map((c) => c.name), [
      '컴퓨터활용능력',
      '한국사능력검정시험',
      'SQLD',
    ]);
    expect(store.wallet.records.first.grade, '2급');
  });

  testWidgets('빈 홈에서 이름 입력 후 기관 자동 완성, 저장 후 조회, 수정, 삭제', (t) async {
    final store = await start(t, const Size(390, 844));
    expectRegistrationOptions(empty: true);
    await capture(t, 'first');
    await tap(t, '직접 입력');
    expectBlankForm(t);
    await capture(t, 'registration');
    await t.enterText(input('자격증명 *'), 'SQLD');
    await t.pumpAndSettle();
    expect(t.widget<TextField>(input('발급기관')).controller!.text, '한국데이터산업진흥원');
    expect(
      t.widget<TextField>(input('발급 링크')).controller!.text,
      'https://www.dataq.or.kr/',
    );
    await t.enterText(input('등급 또는 점수'), '합격');
    await tap(t, '저장하기');
    expect(store.wallet.items.single.grade, '합격');
    expect(store.wallet.items.single.validity(today()), '기간 미입력');
    await store.reload();
    await t.pumpAndSettle();
    await tap(t, 'SQLD');
    expect(find.text('한국데이터산업진흥원'), findsOneWidget);
    await tap(t, '수정하기');
    await tap(t, '만료 없음');
    await t.enterText(input('등급 또는 점수'), '90점');
    await tap(t, '저장하기');
    expect(store.wallet.items.single.grade, '90점');
    expect(store.wallet.items.single.validity(today()), '만료 없음');
    await tap(t, 'SQLD');
    await tap(t, '기록 삭제');
    await tap(t, '삭제');
    expect(store.wallet.items, isEmpty);
    expectRegistrationOptions(empty: true);
    await tap(t, '내 지갑');
    expectRegistrationOptions(empty: true);
  });

  testWidgets('빈 내 지갑에서 취소한 정보는 남지 않으며 목록에 없는 자격증도 등록 가능', (t) async {
    final store = await start(t, const Size(360, 720));
    await tap(t, '내 지갑');
    expectRegistrationOptions(empty: true);
    await tap(t, '직접 입력');
    expectBlankForm(t);
    await t.enterText(input('자격증명 *'), 'SQLD');
    await t.enterText(input('등급 또는 점수'), '합격');
    await t.tap(find.byTooltip('닫기'));
    await t.pumpAndSettle();
    expect(store.wallet.records, isEmpty);
    expectRegistrationOptions(empty: true);
    await tap(t, '직접 입력');
    expectBlankForm(t);
    await t.enterText(input('자격증명 *'), '대학 글쓰기 수료증');
    await tap(t, '저장하기');
    final record = store.wallet.items.single;
    expect(record.name, '대학 글쓰기 수료증');
    expect(record.issuer, isEmpty);
    expect(record.link, isEmpty);
    expect(record.grade, isEmpty);
    expect(find.text(record.name), findsOneWidget);
    await tap(t, '자격증 추가');
    expectRegistrationOptions();
    await tap(t, '직접 입력');
    expectBlankForm(t);
    await t.tap(find.byTooltip('닫기'));
    await t.pumpAndSettle();
    expect(store.wallet.items.single.name, record.name);
  });
  testWidgets('대표 이력, 상세 정보 가리기, 만료 예정 필터', (t) async {
    final store = await start(t, const Size(390, 844), sample: true);
    await capture(t, 'mobile');
    await tap(t, 'SQLD');
    expect(find.text('EXAMPLE-0001'), findsNothing);
    await t.tap(find.byTooltip('번호 보기'));
    await t.pumpAndSettle();
    expect(find.text('EXAMPLE-0001'), findsOneWidget);
    await capture(t, 'details');
    await t.tap(find.byTooltip('닫기'));
    await t.pumpAndSettle();
    await tap(t, '만료 예정');
    expect(find.text('TOEIC'), findsOneWidget);
    expect(find.text('SQLD'), findsNothing);
    await tap(t, 'TOEIC');
    await tap(t, '810점');
    await tap(t, '이 기록을 대표 성적으로 설정');
    expect(store.wallet.items.first.grade, '810점');
    expect(store.wallet.items.length, 4);
    expect(find.text('TOEIC'), findsNothing);
  });
  testWidgets('PC 크기와 좁은 화면에서 탐색', (t) async {
    await start(t, const Size(1280, 850), sample: true);
    await capture(t, 'desktop');
    for (final size in [
      const Size(820, 680),
      const Size(320, 650),
      const Size(430, 930),
      const Size(768, 1024),
    ]) {
      t.view.physicalSize = size;
      await t.pumpAndSettle();
      await tap(t, '시험 일정');
      await tap(t, 'MY');
      await tap(t, '내 지갑');
      await tap(t, '홈');
      expect(t.takeException(), isNull);
    }
  });
  testWidgets('직접 입력과 시험 상태 변경', (t) async {
    final store = await start(t, const Size(1024, 800));
    expectRegistrationOptions(empty: true);
    await capture(t, 'empty-desktop');
    await tap(t, '직접 입력');
    await tap(t, '저장하기');
    expect(find.text('자격증명을 입력해 주세요.'), findsOneWidget);
    await t.enterText(input('자격증명 *'), '사무자동화산업기사');
    await tap(t, '저장하기');
    expect(store.wallet.items.single.name, '사무자동화산업기사');
    await tap(t, '일정 추가');
    await t.enterText(find.byType(TextField).first, 'TOEIC');
    await tap(t, '시험일 *');
    await tap(t, '확인');
    await tap(t, '저장하기');
    expect(store.wallet.exams.single.name, 'TOEIC');
    await tap(t, '시험 일정');
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    await capture(t, 'schedule');
    await tap(t, 'TOEIC');
    await tap(t, '준비 중');
    await tap(t, '합격');
    await tap(t, '저장하기');
    expect(store.wallet.exams.single.stage, Stage.passed);
  });
  testWidgets('예시 지갑은 기기에 저장하지 않음', (t) async {
    final store = await start(t, const Size(380, 800));
    await tap(t, 'MY');
    await tap(t, '예시 지갑 둘러보기');
    expect(store.demo, isTrue);
    await tap(t, '예시 화면 종료 · 내 지갑으로 돌아가기');
    expect(store.wallet.records, isEmpty);
    expect(await store.readLocal(), isNull);
    expectRegistrationOptions(empty: true);
  });
  testWidgets('같은 이름의 기록을 묶거나 추가를 취소할 수 있음', (t) async {
    final store = await start(t, const Size(360, 720), sample: true);
    for (final label in ['취소', '이력에 추가', '따로 저장']) {
      await tap(t, '자격증 추가');
      expectRegistrationOptions();
      await tap(t, '직접 입력');
      expectBlankForm(t);
      await t.enterText(input('자격증명 *'), '컴퓨터활용능력');
      await tap(t, '저장하기');
      await tap(t, label);
      expect(store.wallet.items.length, label == '따로 저장' ? 5 : 4);
      expect(store.wallet.history('2').length, label == '취소' ? 1 : 2);
    }
  });
  testWidgets('자격증 검색과 알림으로 상세 기록 열기', (t) async {
    await start(t, const Size(360, 740), sample: true);
    await tap(t, '전체 보기');
    await t.enterText(find.byType(TextField), '한능검');
    await t.pumpAndSettle();
    expect(find.text('한국사능력검정시험'), findsOneWidget);
    expect(find.text('TOEIC'), findsNothing);
    await t.tap(find.byTooltip('알림'));
    await t.pumpAndSettle();
    await tap(t, 'TOEIC');
    expect(find.text('자격증 상세'), findsOneWidget);
    expect(find.text('대표'), findsOneWidget);
  });
}
