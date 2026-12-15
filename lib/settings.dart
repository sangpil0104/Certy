part of 'main.dart';

extension _Settings on _HomeState {
  Future<void> signOut() async {
    try {
      await store.cloud.signOut();
    } catch (_) {
      if (mounted) message(context, '로그아웃에 실패했어요. 다시 시도해 주세요.');
    }
  }

  Future<void> social(String provider) async {
    try {
      await store.cloud.signIn(provider);
    } catch (_) {
      if (mounted) message(context, '로그인을 시작할 수 없어요. 연결 상태를 확인해 주세요.');
    }
  }

  Future<void> deleteAccount() async {
    final id = store.cloud.userId;
    if (!await confirm(
      context,
      '계정을 삭제할까요?',
      '클라우드에 저장한 자격증과 일정이 모두 삭제됩니다. 복구할 수 없어요.',
      '계정 삭제',
      danger: true,
    )) {
      return;
    }
    if (id == null || id != store.cloud.userId || !mounted) return;
    try {
      await store.cloud.deleteAccount();
    } catch (_) {
      if (mounted) message(context, '계정 삭제를 완료하지 못했어요.');
    }
  }

  Future<void> toggle(bool enabled) async {
    try {
      if (await store.setAlerts(enabled)) return;
    } catch (_) {}
    if (mounted) message(context, '기기의 알림 권한을 확인하고 다시 시도해 주세요.');
  }

  Future<void> importLocal() async {
    final gen = store.generation;
    try {
      final saved = await store.readLocal();
      if (!mounted || gen != store.generation) return;
      if (saved == null) {
        message(context, '기기에 저장한 기록이 없어요.');
        return;
      }
      final local = Wallet.fromJson(saved);
      final ids = wallet.records.map((e) => e.id).toSet();
      final examIds = wallet.exams.map((e) => e.id).toSet();
      final records = local.records.where((e) => !ids.contains(e.id)).toList();
      final exams = local.exams.where((e) => !examIds.contains(e.id)).toList();
      if (records.isEmpty && exams.isEmpty) {
        message(context, '새로 가져올 기록이 없어요.');
        return;
      }
      if (!await confirm(
        context,
        '기기 기록을 가져올까요?',
        '자격 기록 ${records.length}건과 일정 ${exams.length}건을 현재 계정에 복사합니다. 기기에도 원래 기록이 남아요.',
        '복사하기',
      )) {
        return;
      }
      if (!mounted || gen != store.generation) return;
      await persist(
        Wallet(
          records: [...wallet.records, ...records],
          exams: [...wallet.exams, ...exams],
        ),
        gen,
      );
    } catch (_) {
      if (mounted) message(context, '기기 기록을 읽지 못했어요.');
    }
  }

  Widget settings() {
    final cloud = store.cloud;
    final signed = cloud.signedIn;
    final mobile = store.reminders.supported;
    final desktop = wide(context);
    Widget note(String text) =>
        Text(text, style: type(14, color: muted, weight: 500));
    Widget label(String text) => Text(text, style: type(18, weight: 700));
    if (store.demo) {
      return Panel(
        Column(
          children: [
            label('예시 지갑'),
            gap(8),
            note('예시 화면에서 변경한 내용은 저장되지 않아요.'),
            gap(18),
            FilledButton(onPressed: preview, child: const Text('예시 화면 종료')),
          ],
        ),
      );
    }
    final account = Panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: soft,
                child: Icon(Icons.person_outline_rounded, color: blue),
              ),
              gap(12),
              Expanded(
                child: label(
                  signed
                      ? cloud.email ?? '로그인한 계정'
                      : kIsWeb
                      ? '이 브라우저의 지갑'
                      : '이 기기의 지갑',
                ),
              ),
            ],
          ),
          gap(15),
          if (!signed) ...[
            note(
              kIsWeb
                  ? '현재 브라우저에만 저장돼요. 사이트 데이터를 지우면 기록도 사라져요.'
                  : '현재 기기에만 저장돼요. 앱을 삭제하면 기록도 사라질 수 있어요.',
            ),
            gap(18),
            line,
            gap(18),
            label('클라우드 동기화'),
            gap(9),
            if (!CertyCloud.configured || CertyCloud.providers.isEmpty)
              note('이 버전에서는 클라우드 연결을 준비 중이에요.')
            else ...[
              note('로그인하면 기기마다 같은 지갑을 열 수 있어요. 기기 기록은 로그인 후 따로 가져올 수 있어요.'),
              for (final p in CertyCloud.providers) ...[
                gap(10),
                OutlinedButton(
                  onPressed: () => social(p),
                  child: Text(
                    '${switch (p) {
                      'google' => 'Google',
                      'kakao' => '카카오',
                      _ => 'Apple',
                    }} 로그인',
                  ),
                ),
              ],
            ],
          ] else ...[
            note('현재 계정의 클라우드에 저장돼요. 다른 기기에서 수정했다면 최신 지갑을 불러오세요.'),
            if (kIsWeb) note('이 브라우저를 새로고침하면 다시 로그인해야 해요.'),
            gap(16),
            FilledButton.tonalIcon(
              onPressed: store.reload,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('최신 지갑 불러오기'),
            ),
            TextButton(
              onPressed: importLocal,
              child: const Text('기기에 저장한 기록 가져오기'),
            ),
            line,
            TextButton(onPressed: signOut, child: const Text('로그아웃')),
            TextButton(
              onPressed: deleteAccount,
              child: Text('계정 삭제', style: type(14, color: coral)),
            ),
          ],
        ],
      ),
    );
    final prefs = Column(
      children: [
        Panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: label('만료 및 시험 접수 알림')),
                  if (mobile) Switch(value: store.alerts, onChanged: toggle),
                ],
              ),
              gap(9),
              note(
                mobile
                    ? '만료 90일, 30일, 7일 전과 접수 시작일 및 마감일에 알려드려요. 한국 시간 오전 9시 기준이에요.'
                    : '상단 알림에서 만료 예정 자격증과 시험 접수 일정을 확인하세요. 기기 알림은 모바일 앱에서 설정할 수 있어요.',
              ),
              if (store.alertError)
                Text(
                  '예약에 실패했어요. 알림을 다시 설정해 주세요.',
                  style: type(14, color: coral),
                ),
            ],
          ),
        ),
        gap(16),
        Panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              label('개인정보 보호'),
              gap(9),
              note('자격번호는 상세 화면에서 직접 눌러야 보여요. 사진과 PDF는 기기에서만 읽고 원본은 보관하지 않아요.'),
              gap(15),
              line,
              gap(9),
              ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: preview,
                title: Text('예시 지갑 둘러보기', style: type(15)),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Certy',
                  applicationVersion: '0.1.0',
                ),
                title: Text('오픈소스 라이선스', style: type(15)),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
      ],
    );
    if (desktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: account),
          gap(20),
          Expanded(child: prefs),
        ],
      );
    }
    return Column(children: [account, gap(16), prefs]);
  }
}
