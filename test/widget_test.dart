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

  testWidgets('빠른 등록과 저장 후 조회, 수정, 삭제', (t) async {
    final store = await start(t, const Size(390, 844));
    await capture(t, 'first');
    await tap(t, 'SQLD');
    await capture(t, 'registration');
    await t.enterText(find.byType(TextField).at(1), '합격');
    await tap(t, '저장하기');
    expect(store.wallet.items.single.grade, '합격');
    expect(store.wallet.items.single.validity(today()), '기간 미입력');
    await store.reload();
    await t.pumpAndSettle();
    await tap(t, 'SQLD');
    expect(find.text('한국데이터산업진흥원'), findsOneWidget);
    await tap(t, '수정하기');
    await tap(t, '만료 없음');
    await t.enterText(find.byType(TextField).at(1), '90점');
    await tap(t, '저장하기');
    expect(store.wallet.items.single.grade, '90점');
    expect(store.wallet.items.single.validity(today()), '만료 없음');
    await tap(t, 'SQLD');
    await tap(t, '기록 삭제');
    await tap(t, '삭제');
    expect(store.wallet.items, isEmpty);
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
    await capture(t, 'empty-desktop');
    await tap(t, '자격증 추가');
    await tap(t, '직접 입력');
    await tap(t, '저장하기');
    expect(find.text('자격증명을 입력해 주세요.'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '사무자동화산업기사');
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
    await tap(t, '예시 지갑 둘러보기');
    expect(store.demo, isTrue);
    await tap(t, '예시 화면 종료 · 내 지갑으로 돌아가기');
    expect(store.wallet.records, isEmpty);
    expect(await store.readLocal(), isNull);
  });
  testWidgets('같은 이름의 기록을 묶거나 추가를 취소할 수 있음', (t) async {
    final store = await start(t, const Size(360, 720), sample: true);
    for (final label in ['취소', '이력에 추가', '따로 저장']) {
      await tap(t, '자격증 추가');
      await tap(t, '컴퓨터활용능력');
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
