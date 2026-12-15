part of 'main.dart';

extension _Dashboard on _HomeState {
  Widget section(String name, {String? more, VoidCallback? action}) => Row(
    children: [
      Expanded(
        child: Text(name, style: type(wide(context) ? 21 : 18, weight: 730)),
      ),
      if (more != null)
        TextButton(
          onPressed: action,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.only(left: 8),
            foregroundColor: muted,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(more, style: type(14, color: muted, weight: 550)),
              const Icon(Icons.chevron_right_rounded, size: 18),
            ],
          ),
        ),
    ],
  );
  Widget lines(Iterable<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, child) in children.indexed) ...[if (i > 0) line, child],
    ],
  );
  Widget entry(
    String name,
    Widget icon,
    Widget trailing,
    VoidCallback onTap, {
    String? info,
  }) {
    return InkWell(
      borderRadius: rounded(12),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: wide(context) ? 17 : 14),
        child: Row(
          children: [
            icon,
            gap(13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: type(wide(context) ? 17 : 16, weight: 650),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (info != null) ...[
                    gap(3),
                    Text(info, style: type(14, color: muted, weight: 500)),
                  ],
                ],
              ),
            ),
            gap(8),
            trailing,
          ],
        ),
      ),
    );
  }

  Widget credentialRow(Credential c) {
    final soon = c.expiring(now);
    final validity = c.validity(now);
    final color = soon ? coral : muted;
    return entry(
      c.name,
      CategoryIcon(c.name, c.kind, size: wide(context) ? 46 : 40),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: soon
                ? const EdgeInsets.symmetric(horizontal: 9, vertical: 5)
                : null,
            decoration: BoxDecoration(
              color: soon ? const Color(0xfffff0e8) : null,
              borderRadius: rounded(9),
            ),
            child: Text(
              validity,
              style: type(14, color: color, weight: soon ? 700 : 500),
            ),
          ),
          gap(5),
          const Icon(
            Icons.chevron_right_rounded,
            size: 19,
            color: Color(0xffacb6c7),
          ),
        ],
      ),
      () => details(c),
    );
  }

  Widget emptyWallet({required bool onHome}) {
    final desktop = wide(context);
    return Panel(
      Padding(
        padding: EdgeInsets.fromLTRB(
          desktop ? 26 : 18,
          desktop ? 18 : 12,
          desktop ? 26 : 18,
          desktop ? 24 : 18,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onHome) SizedBox(height: 48, child: section('내 지갑')),
            gap(desktop ? 35 : 20),
            const Icon(
              Icons.account_balance_wallet_rounded,
              size: 46,
              color: Color(0xff9cb8ff),
            ),
            gap(14),
            Text(
              '아직 등록한 자격증이 없어요',
              textAlign: TextAlign.center,
              style: type(16, color: muted),
            ),
            gap(desktop ? 38 : 26),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: RegistrationActions(
                  onCreate: (scan) => edit(scan: scan),
                ),
              ),
            ),
          ],
        ),
      ),
      inset: 0,
    );
  }

  Widget dashboard(bool desktop) {
    final items = wallet.items
      ..sort((a, b) {
        final x = a.expiring(now), y = b.expiring(now);
        return x == y
            ? (x ? a.expires!.compareTo(b.expires!) : 0)
            : x
            ? -1
            : 1;
      });
    final future = wallet.upcoming(now);
    final inset = desktop ? 26.0 : 18.0;
    final left = items.isEmpty
        ? emptyWallet(onHome: true)
        : Panel(
            Padding(
              padding: EdgeInsets.fromLTRB(inset, desktop ? 18 : 12, inset, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  section(
                    '내 지갑',
                    more: '전체 보기',
                    action: () => navigate(PageTab.wallet),
                  ),
                  gap(2),
                  lines(items.take(5).map(credentialRow)),
                ],
              ),
            ),
            inset: 0,
          );
    final right = Panel(
      Padding(
        padding: EdgeInsets.fromLTRB(
          inset,
          desktop ? 18 : 12,
          inset,
          desktop ? 24 : 18,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            section(
              '다가오는 시험',
              more: '일정 보기',
              action: () => navigate(PageTab.exams),
            ),
            if (future.isEmpty) ...[
              gap(desktop ? 35 : 20),
              const Center(
                child: Icon(
                  Icons.calendar_month_rounded,
                  size: 46,
                  color: Color(0xff9cb8ff),
                ),
              ),
              gap(14),
              Center(
                child: Text('예정된 시험이 없어요', style: type(16, color: muted)),
              ),
              gap(desktop ? 38 : 26),
            ] else ...[
              gap(5),
              lines(future.take(3).map((e) => examTile(e, compact: true))),
              gap(15),
            ],
            FilledButton.tonalIcon(
              onPressed: () => exam(),
              style: FilledButton.styleFrom(
                backgroundColor: soft,
                foregroundColor: blue,
                minimumSize: const Size(44, 46),
              ),
              icon: const Icon(Icons.add_rounded, size: 19),
              label: const Text('일정 추가'),
            ),
          ],
        ),
      ),
      inset: 0,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SummaryHero(
          count: wallet.items.length,
          due: wallet.due(now).length,
          open: () => navigate(PageTab.wallet),
          openDue: () => navigate(PageTab.wallet, Filter.due),
        ),
        gap(desktop ? 26 : 19),
        if (desktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 60, child: left),
              gap(24),
              Expanded(flex: 40, child: right),
            ],
          )
        else ...[
          left,
          gap(18),
          right,
        ],
      ],
    );
  }

  Widget examTile(Exam e, {bool compact = false}) {
    final active = e.upcoming(now);
    final d = dday(until(e.date, now));
    final reg = e.registration(now);
    final small = compact || !wide(context);
    return InkWell(
      onTap: () => exam(e),
      borderRadius: rounded(12),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: small ? 16 : 20),
        child: Row(
          children: [
            Container(
              width: small ? 56 : 66,
              padding: const EdgeInsets.symmetric(vertical: 9),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? soft : canvas,
                borderRadius: rounded(11),
              ),
              child: Text(
                active
                    ? d
                    : e.stage == Stage.passed
                    ? '합격'
                    : e.stage == Stage.taken
                    ? '응시'
                    : '종료',
                style: type(
                  small ? 14 : 16,
                  color: active ? blue : muted,
                  weight: 750,
                ),
              ),
            ),
            gap(14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.name,
                    style: type(16, weight: 680),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  gap(3),
                  Text(
                    stamp(e.date),
                    style: type(14, color: muted, weight: 500),
                  ),
                  if (reg != null) ...[
                    gap(4),
                    Text(reg, style: type(13, color: mint)),
                  ],
                ],
              ),
            ),
            if (!compact && active)
              Text(e.stage.label, style: type(13, color: muted)),
            if (!compact)
              const Icon(Icons.chevron_right_rounded, size: 19, color: muted),
          ],
        ),
      ),
    );
  }

  Widget schedule() {
    final all = wallet.exams.toList()
      ..sort((a, b) {
        final x = a.upcoming(now), y = b.upcoming(now);
        if (x != y) return x ? -1 : 1;
        return x ? a.date.compareTo(b.date) : b.date.compareTo(a.date);
      });
    if (all.isEmpty) {
      return emptyMessage(
        Icons.calendar_today_rounded,
        '등록한 시험이 없어요',
        '시험일과 접수 기간을 등록해 보세요.',
      );
    }
    return Panel(lines(all.map((e) => examTile(e))));
  }

  Widget emptyMessage(IconData icon, String title, String sub) => Panel(
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 56),
      child: Column(
        children: [
          Icon(icon, color: blue, size: 42),
          gap(16),
          Text(title, style: type(18, weight: 700)),
          gap(7),
          Text(
            sub,
            style: type(15, color: muted, weight: 500),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
  Widget inventory() {
    if (wallet.records.isEmpty) return emptyWallet(onHome: false);
    final q = query.text.trim().toLowerCase();
    final all = wallet.items
        .where(
          (e) =>
              (e.name.toLowerCase().contains(q) ||
                  e.issuer.toLowerCase().contains(q) ||
                  (q.isNotEmpty &&
                      matchItem(q) != null &&
                      matchItem(e.name) == matchItem(q))) &&
              switch (filter) {
                Filter.all => true,
                Filter.due => e.expiring(now),
                Filter.expired => e.expired(now),
              },
        )
        .toList();
    if (filter == Filter.due) {
      all.sort((a, b) => a.expires!.compareTo(b.expires!));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: query,
          onChanged: (_) => refreshView(),
          style: type(16),
          decoration: InputDecoration(
            fillColor: white,
            hintText: '자격증명 또는 발급기관 검색',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: q.isEmpty
                ? null
                : IconButton(
                    tooltip: '검색어 지우기',
                    onPressed: () {
                      query.clear();
                      refreshView();
                    },
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
        gap(16),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final f in Filter.values)
              ChoiceChip(
                showCheckmark: false,
                side: BorderSide.none,
                shape: const StadiumBorder(),
                selectedColor: blue,
                backgroundColor: white,
                selected: filter == f,
                label: Text(
                  f.label,
                  style: type(14, color: filter == f ? white : muted),
                ),
                onSelected: (_) => chooseFilter(f),
              ),
          ],
        ),
        gap(16),
        if (all.isEmpty)
          emptyMessage(
            Icons.account_balance_wallet_outlined,
            filter == Filter.due && q.isEmpty
                ? '만료 예정인 자격증이 없어요'
                : '해당하는 자격증이 없어요',
            filter == Filter.due ? '90일 이내에 만료되는 기록만 보여요.' : '검색어나 필터를 바꿔 보세요.',
          )
        else
          Panel(lines(all.map(credentialRow)), inset: wide(context) ? 24 : 16),
      ],
    );
  }
}
