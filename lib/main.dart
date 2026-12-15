import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'collect.dart';
import 'design.dart';
import 'details.dart';
import 'forms.dart';
import 'services/cloud.dart';
import 'services/scan.dart';
import 'store.dart';
import 'wallet.dart';

part 'dashboard.dart';
part 'settings.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Pretendard',
    ], await rootBundle.loadString('assets/fonts/LICENSE'));
  });
  final store = WalletStore();
  runApp(CertyApp(store: store));
  unawaited(
    store.start(sample: kIsWeb && Uri.base.queryParameters['demo'] == '1'),
  );
}

class CertyApp extends StatelessWidget {
  const CertyApp({super.key, required this.store});
  final WalletStore store;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Certy',
    debugShowCheckedModeBanner: false,
    theme: certyTheme,
    locale: const Locale('ko', 'KR'),
    supportedLocales: const [Locale('ko', 'KR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Home(store: store),
  );
}

enum PageTab {
  home('홈', Icons.home_rounded, Icons.home_outlined),
  wallet(
    '내 지갑',
    Icons.account_balance_wallet_rounded,
    Icons.account_balance_wallet_outlined,
  ),
  exams('시험 일정', Icons.calendar_month_rounded, Icons.calendar_month_outlined),
  me('MY', Icons.person_rounded, Icons.person_outline_rounded);

  const PageTab(this.label, this.on, this.off);
  final String label;
  final IconData on, off;
}

enum Filter {
  all('전체'),
  due('만료 예정'),
  expired('만료됨');

  const Filter(this.label);
  final String label;
}

class Home extends StatefulWidget {
  const Home({super.key, required this.store});
  final WalletStore store;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  PageTab tab = PageTab.home;
  Filter filter = Filter.all;
  DateTime now = today();
  late final Timer timer;
  final scroller = ScrollController();
  final query = TextEditingController();
  WalletStore get store => widget.store;
  Wallet get wallet => store.wallet;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(minutes: 1), (_) => _tick());
    store.addListener(_onStore);
  }

  void _onStore() {
    if (store.loading) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      tab = PageTab.home;
      query.clear();
      filter = Filter.all;
    }
    setState(() {});
  }

  void _tick() {
    if (today() != now) setState(() => now = today());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }

  @override
  void dispose() {
    timer.cancel();
    store.removeListener(_onStore);
    scroller.dispose();
    query.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void navigate(PageTab next, [Filter view = Filter.all]) {
    FocusScope.of(context).unfocus();
    setState(() {
      tab = next;
      filter = view;
      query.clear();
    });
    if (scroller.hasClients) scroller.jumpTo(0);
  }

  void refreshView() => setState(() {});
  void chooseFilter(Filter next) => setState(() => filter = next);
  void preview() {
    navigate(PageTab.home);
    store.preview(!store.demo);
  }

  Future<bool> persist(Wallet next, int gen) async {
    try {
      await store.save(next, gen);
      if (mounted && store.alertError) {
        message(context, '내용은 저장했지만 알림 예약은 실패했어요. MY에서 다시 설정해 주세요.');
      }
      return true;
    } on CertyCloudConflict {
      if (mounted &&
          await confirm(
            context,
            '다른 기기에서 변경했어요',
            '이번 수정은 저장되지 않았어요. 최신 지갑을 불러오면 이번 수정 내용은 사라져요.',
            '다시 불러오기',
          )) {
        await store.reload();
      }
    } catch (_) {
      if (mounted &&
          gen == store.generation &&
          await confirm(
            context,
            '저장하지 못했어요',
            '기기 저장 공간과 연결을 확인해 주세요. 취소하면 이번 변경 내용이 사라져요.',
            '다시 시도',
          ) &&
          mounted &&
          gen == store.generation) {
        return persist(next, gen);
      }
    }
    return false;
  }

  Future<void> add() async {
    final gen = store.generation;
    final choice = await sheet<AddChoice>(
      context,
      SheetBody(
        '자격증 추가',
        RegistrationActions(
          onCreate: (choice) => Navigator.pop(context, choice),
        ),
      ),
    );
    if (!mounted || choice == null || gen != store.generation) return;
    await register(choice);
  }

  Future<void> register(AddChoice choice) async {
    final gen = store.generation;
    final batch = choice.batch;
    if (!choice.lookup && batch == null) return edit();
    if (batch != null && batch.records.length == 1 && batch.failedFiles == 0) {
      return edit(scan: batch.records.single);
    }
    final result = await sheet<ImportResult>(
      context,
      CollectSheet(
        wallet: wallet,
        initial: batch,
        cloud: store.cloud.signedIn,
        demo: store.demo,
      ),
    );
    if (!mounted || result == null || gen != store.generation) return;
    if (await persist(result.wallet, gen) &&
        mounted &&
        gen == store.generation) {
      navigate(PageTab.wallet);
      if (!store.alertError) {
        message(
          context,
          store.demo ? '예시 지갑에만 반영했어요.' : '기록 ${result.count}건을 지갑에 추가했어요.',
        );
      }
    }
  }

  Future<void> edit({
    Credential? original,
    Credential? parent,
    ScanResult? scan,
  }) async {
    final gen = store.generation;
    final result = await sheet<RecordChange>(
      context,
      RecordForm(original: original, parent: parent, scan: scan),
    );
    if (!mounted || result == null || gen != store.generation) return;
    var record = result.record;
    var primary = result.primary;
    if (parent == null && original == null) {
      final same = wallet.items
          .where((c) => c.name.toLowerCase() == record.name.toLowerCase())
          .firstOrNull;
      if (same != null) {
        final group = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('같은 이름의 자격증이 있어요', style: type(19, weight: 700)),
            content: Text(
              '기존 자격증에 새 응시 이력으로 추가할 수 있어요.',
              style: type(15, color: muted),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('취소'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('따로 저장'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('이력에 추가'),
              ),
            ],
          ),
        );
        if (group == null) return;
        if (group) {
          record = Credential.fromJson({
            ...record.toJson(),
            'group': same.group,
          });
          primary = false;
        }
      }
    }
    if (!mounted || gen != store.generation) return;
    if (await persist(wallet.save(record, primary: primary), gen) && mounted) {
      if (tab == PageTab.wallet) navigate(PageTab.wallet);
      if (!store.alertError) {
        message(context, store.demo ? '예시 지갑에만 반영했어요.' : '저장했어요.');
      }
    }
  }

  Future<void> details(Credential selected) async {
    final gen = store.generation;
    final response = await sheet<Selection>(context, Details(wallet, selected));
    if (response == null || !mounted || gen != store.generation) return;
    final entry = response.record;
    switch (response.action) {
      case RecordAction.add:
        await edit(parent: entry);
      case RecordAction.edit:
        await edit(original: entry);
      case RecordAction.remove:
        if (await confirm(
          context,
          '이 기록을 삭제할까요?',
          '${entry.name}의 선택한 응시 이력 한 건이 삭제돼요.',
          '삭제',
          danger: true,
        )) {
          await persist(wallet.remove(entry.id), gen);
        }
      case RecordAction.select:
        await persist(wallet.save(entry, primary: true), gen);
    }
  }

  Future<void> exam([Exam? original]) async {
    final gen = store.generation;
    final result = await sheet<Object>(context, ExamForm(old: original));
    if (result == null || !mounted || gen != store.generation) return;
    final next = result is Exam
        ? wallet.saveExam(result)
        : wallet.removeExam(original!.id);
    await persist(next, gen);
  }

  Future<void> alerts() async {
    final result = await sheet<Object>(context, Alerts(wallet, now));
    if (!mounted) return;
    if (result is Credential) await details(result);
    if (result is Exam) await exam(result);
  }

  @override
  Widget build(BuildContext context) {
    final desktop = wide(context);
    final busy = store.loading || store.saving;
    final ready = !store.loading && !store.unavailable;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            AbsorbPointer(
              absorbing: busy,
              child: Column(
                children: [
                  topBar(desktop),
                  if (store.demo)
                    ColoredBox(
                      color: soft,
                      child: Center(
                        child: TextButton.icon(
                          onPressed: preview,
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: const Text('예시 화면 종료 · 내 지갑으로 돌아가기'),
                        ),
                      ),
                    ),
                  Expanded(
                    child: !ready
                        ? loadState()
                        : Align(
                            alignment: Alignment.topCenter,
                            child: SingleChildScrollView(
                              controller: scroller,
                              padding: EdgeInsets.fromLTRB(
                                desktop ? 38 : 18,
                                desktop ? 40 : 18,
                                desktop ? 38 : 18,
                                46,
                              ),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 1040,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    heading(desktop),
                                    gap(desktop ? 24 : 17),
                                    switch (tab) {
                                      PageTab.home => dashboard(desktop),
                                      PageTab.wallet => inventory(),
                                      PageTab.exams => schedule(),
                                      PageTab.me => settings(),
                                    },
                                  ],
                                ),
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            if (store.saving) const LinearProgressIndicator(minHeight: 3),
          ],
        ),
      ),
      bottomNavigationBar: desktop || !ready
          ? null
          : AbsorbPointer(
              absorbing: busy,
              child: Material(
                color: white,
                child: SafeArea(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: border)),
                    ),
                    child: Row(
                      children: [
                        for (final p in PageTab.values)
                          Expanded(child: nav(p, false)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget loadState() => Center(
    child: store.loading
        ? const CircularProgressIndicator()
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('지갑을 불러올 수 없어요.', style: type(18)),
              gap(8),
              Text('네트워크와 기기의 저장 권한을 확인해 주세요.', style: type(14, color: muted)),
              gap(18),
              FilledButton(
                onPressed: () => store.start(),
                child: const Text('다시 시도'),
              ),
              if (store.cloud.signedIn)
                TextButton(onPressed: signOut, child: const Text('로그아웃')),
            ],
          ),
  );

  Widget nav(PageTab page, bool desktop) {
    final active = tab == page;
    final color = active ? blue : muted;
    final text = Text(
      page.label,
      style: type(desktop ? 16 : 12, color: color, weight: active ? 750 : 550),
    );
    return Semantics(
      selected: active,
      button: true,
      child: InkWell(
        onTap: () => navigate(page),
        borderRadius: rounded(12),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: desktop ? 22 : 4,
            vertical: desktop ? 12 : 7,
          ),
          child: desktop
              ? text
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(active ? page.on : page.off, size: 25, color: color),
                    gap(3),
                    text,
                  ],
                ),
        ),
      ),
    );
  }

  Widget topBar(bool desktop) {
    final hasAlerts =
        wallet.due(now).isNotEmpty ||
        wallet.upcoming(now).any((e) => e.registration(now) != null);
    return Material(
      color: desktop ? white : canvas,
      child: Container(
        height: desktop ? 78 : 60,
        padding: EdgeInsets.symmetric(horizontal: desktop ? 38 : 18),
        decoration: desktop
            ? const BoxDecoration(
                border: Border(bottom: BorderSide(color: border)),
              )
            : null,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: Row(
              children: [
                InkWell(
                  onTap: () => navigate(PageTab.home),
                  borderRadius: rounded(8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CustomPaint(
                        size: Size.square(desktop ? 37 : 32),
                        painter: const Logo(),
                      ),
                      gap(7),
                      Text(
                        'Certy',
                        style: type(
                          desktop ? 29 : 26,
                          weight: 800,
                          spacing: -1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (desktop) ...[
                  for (final p in PageTab.values) nav(p, true),
                  const Spacer(),
                  gap(56),
                ],
                IconButton(
                  tooltip: '알림',
                  onPressed: alerts,
                  icon: Badge(
                    isLabelVisible: hasAlerts,
                    backgroundColor: const Color(0xffff735d),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      size: 27,
                      color: ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget heading(bool desktop) {
    final schedule = tab == PageTab.exams;
    final text = tab == PageTab.home
        ? '나의 자격증'
        : tab == PageTab.me
        ? '내 설정'
        : tab.label;
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: type(desktop ? 31 : 25, weight: 760, spacing: -.85),
          ),
        ),
        if (schedule || (tab != PageTab.me && wallet.records.isNotEmpty))
          FilledButton.icon(
            onPressed: schedule ? () => exam() : () => add(),
            style: FilledButton.styleFrom(
              minimumSize: Size(42, desktop ? 46 : 40),
              textStyle: type(desktop ? 15 : 14, weight: 700),
              padding: EdgeInsets.symmetric(horizontal: desktop ? 18 : 13),
            ),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: Text(schedule ? '일정 추가' : '자격증 추가'),
          ),
      ],
    );
  }
}
