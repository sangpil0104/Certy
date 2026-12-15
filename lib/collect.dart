import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'design.dart';
import 'forms.dart';
import 'import_plan.dart';
import 'services/scan.dart';
import 'wallet.dart';

typedef ImportResult = ({Wallet wallet, int count});

class CollectSheet extends StatefulWidget {
  const CollectSheet({
    super.key,
    required this.wallet,
    required this.cloud,
    required this.demo,
    this.initial,
  });
  final Wallet wallet;
  final bool cloud, demo;
  final BatchScan? initial;

  @override
  State<CollectSheet> createState() => _CollectSheetState();
}

class _CollectSheetState extends State<CollectSheet> {
  final selected = <int>{};
  ImportPlan? plan;
  String? error;
  bool busy = false, more = false, adding = false;
  int failed = 0, done = 0, total = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) prepare(widget.initial!);
  }

  String? issue(Credential row) {
    if (row.name.isEmpty) return '자격증명을 입력해 주세요';
    if (row.acquired case final date?) {
      if (date.isAfter(today())) return '취득일을 확인해 주세요';
      if (row.expires?.isBefore(date) == true) return '유효기간을 확인해 주세요';
    }
    return null;
  }

  void prepare(BatchScan batch) {
    if (batch.records.isEmpty) {
      error = '읽을 수 있는 자격증이 없어요. 선명한 사진이나 잠금이 없는 PDF를 선택해 주세요.';
      return;
    }
    final previous = plan;
    final existing = previous?.incoming.length ?? 0;
    if (existing + batch.records.length > 50) {
      error = '한 번에 50건까지 가져올 수 있어요. 자료를 나눠서 선택해 주세요.';
      return;
    }
    final prefix = newId();
    final next = ImportPlan(widget.wallet, [
      if (previous != null) ...previous.incoming,
      for (final (i, scan) in batch.records.indexed)
        scannedRecord(scan, 'import-$prefix-${existing + i}'),
    ]);
    for (final (i, row) in next.incoming.indexed) {
      if (i < existing) continue;
      if (!next.duplicate(i) && !next.similar(i) && issue(row) == null) {
        selected.add(i);
      }
    }
    failed += batch.failedFiles;
    plan = next;
    adding = false;
    error = null;
  }

  Future<void> files() async {
    setState(() {
      error = null;
      busy = true;
      total = done = 0;
    });
    try {
      final batch = await scanCertificates(
        cancelled: () => !mounted,
        onProgress: (n, count) {
          if (mounted) {
            setState(() {
              done = n;
              total = count;
            });
          }
        },
      );
      if (mounted && batch != null) prepare(batch);
    } on ScanException catch (e) {
      if (mounted) error = e.message;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> paste() async {
    final drafts = await sheet<List<ScanResult>>(context, const _PasteSheet());
    if (!mounted || drafts == null) return;
    setState(() => prepare(BatchScan(records: drafts, failedFiles: 0)));
  }

  Future<void> edit(int index) async {
    final previous = plan!;
    final change = await sheet<RecordChange>(
      context,
      RecordForm(original: previous.incoming[index], draft: true),
    );
    if (!mounted || change == null) return;
    final next = ImportPlan(
      widget.wallet,
      [...previous.incoming]..[index] = change.record,
    );
    setState(() {
      plan = next;
      selected.removeWhere(
        (i) => next.duplicate(i) || (next.similar(i) && !previous.similar(i)),
      );
      if (!next.duplicate(index) &&
          !next.similar(index) &&
          (previous.duplicate(index) ||
              issue(previous.incoming[index]) != null)) {
        selected.add(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (busy) {
      return SheetBody(
        '조회 결과 가져오기',
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            gap(18),
            const CircularProgressIndicator(),
            gap(16),
            Text(
              total == 0 ? '파일을 선택해 주세요' : '기기에서 읽고 있어요  $done / $total',
              style: type(15),
            ),
            gap(12),
          ],
        ),
      );
    }
    final current = plan;
    if (current != null && !adding) return review(current);
    return SheetBody(
      '자격증 모아오기',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          step(1, '본인인증 후 조회하기'),
          gap(9),
          Text(
            '외부 서비스에서 본인인증 후 돌아오세요.\n조회 결과는 Certy로 자동 전송되지 않아요.',
            style: type(14, color: muted, weight: 500),
          ),
          gap(12),
          Material(
            color: canvas,
            borderRadius: rounded(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                source(
                  '네이버 자격증',
                  '대한상공회의소 · 한국산업인력공단 등',
                  'https://license.nid.naver.com/',
                  Icons.workspace_premium_outlined,
                  mint,
                ),
                line,
                source(
                  '공공 마이데이터',
                  '전자문서지갑으로 받기 · 모바일은 정부24',
                  'https://www.mydata.go.kr/pc/intro/main.do',
                  Icons.account_balance_outlined,
                  blue,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => setState(() => more = !more),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text('발급기관별로 조회하기', style: type(14, color: muted)),
                ),
                gap(3),
                Icon(
                  more ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                  color: muted,
                ),
              ],
            ),
          ),
          if (more) ...[
            for (final item in catalog)
              source(item.name, item.issuer, item.url),
            source('Q-Net', '한국산업인력공단', qnetUrl),
            gap(12),
          ],
          line,
          gap(20),
          step(2, '조회 결과 가져오기'),
          gap(9),
          Text(
            '본인의 조회 화면이나 확인서를 선택하세요.\n기기에서 읽고 원본은 저장하지 않아요.',
            style: type(14, color: muted, weight: 500),
          ),
          gap(16),
          FilledButton.icon(
            onPressed: files,
            icon: const Icon(Icons.photo_library_outlined, size: 19),
            label: const Text('사진 · PDF 선택'),
          ),
          gap(8),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              backgroundColor: soft,
              foregroundColor: blue,
            ),
            onPressed: paste,
            icon: const Icon(Icons.content_paste_rounded, size: 18),
            label: const Text('목록 붙여넣기'),
          ),
          gap(11),
          Text(
            '최대 10개 · 각 15MB 이하 · PDF 첫 페이지만',
            textAlign: TextAlign.center,
            style: type(12, color: muted, weight: 500),
          ),
          if (error != null) ...[
            gap(12),
            Text(error!, style: type(14, color: coral)),
          ],
        ],
      ),
      key: const ValueKey('lookup'),
      footer: current == null
          ? null
          : TextButton(
              onPressed: () => setState(() {
                adding = false;
                error = null;
              }),
              child: Text('기존 ${current.incoming.length}건 검토로 돌아가기'),
            ),
    );
  }

  Widget step(int index, String title) => Row(
    children: [
      CircleAvatar(
        radius: 11,
        backgroundColor: soft,
        child: Text('$index', style: type(14, color: blue, weight: 750)),
      ),
      gap(8),
      Expanded(child: Text(title, style: type(17, weight: 700))),
    ],
  );

  Widget source(
    String name,
    String description,
    String address, [
    IconData? icon,
    Color color = blue,
  ]) => InkWell(
    onTap: () => visit(context, address),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
      child: Row(
        children: [
          if (icon != null) ...[Icon(icon, color: color, size: 24), gap(11)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: type(15, weight: 700)),
                gap(3),
                Text(description, style: type(12.5, weight: 500, color: muted)),
              ],
            ),
          ),
          gap(6),
          const Icon(Icons.open_in_new_rounded, size: 17, color: muted),
        ],
      ),
    ),
  );

  Widget review(ImportPlan current) {
    final destination = widget.demo
        ? '예시 지갑을 종료하면 사라져요.'
        : widget.cloud
        ? '자격번호를 포함한 선택 기록이 클라우드에 동기화돼요.'
        : kIsWeb
        ? '선택한 기록은 이 브라우저에만 저장돼요.'
        : '선택한 기록은 이 기기에만 저장돼요.';
    return SheetBody(
      '가져올 자격증 확인',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '인식한 ${current.incoming.length}건을 원본과 비교해 주세요.\n연필을 눌러 번호와 날짜를 수정할 수 있어요.',
            style: type(14, color: muted, weight: 500),
          ),
          if (failed > 0) ...[
            gap(10),
            Text('읽지 못한 파일 $failed개는 제외했어요.', style: type(14, color: coral)),
          ],
          gap(16),
          line,
          for (final (index, row) in current.incoming.indexed) ...[
            item(current, index, row),
            line,
          ],
          gap(6),
          if (current.incoming.length < 50)
            TextButton.icon(
              onPressed: () => setState(() => adding = true),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('자료 더 가져오기'),
            ),
        ],
      ),
      key: const ValueKey('review'),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            destination,
            textAlign: TextAlign.center,
            style: type(13, color: muted, weight: 500),
          ),
          gap(10),
          FilledButton(
            onPressed: selected.isEmpty
                ? null
                : () => Navigator.pop(context, (
                    wallet: current.apply(selected),
                    count: selected.length,
                  )),
            child: Text('${selected.length}건 저장하기'),
          ),
        ],
      ),
    );
  }

  Widget item(ImportPlan current, int index, Credential row) {
    final duplicate = current.duplicate(index);
    final problem = issue(row);
    final allowed = !duplicate && problem == null;
    final checked = selected.contains(index);
    void toggle() => setState(() {
      if (!selected.remove(index)) selected.add(index);
    });
    final number = row.number;
    final info = [
      if (row.acquired != null)
        '${row.kind == Kind.language ? '응시' : '취득'} ${stamp(row.acquired!)}',
      if (number.isNotEmpty)
        number.length < 5
            ? '번호 ••••'
            : '번호 ••••${number.substring(number.length - 4)}',
    ].join('  ·  ');
    return Row(
      children: [
        Checkbox(
          value: checked,
          onChanged: allowed ? (_) => toggle() : null,
          visualDensity: VisualDensity.compact,
        ),
        gap(4),
        Expanded(
          child: InkWell(
            onTap: allowed ? toggle : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [
                      row.name.isEmpty ? '이름 미인식' : row.name,
                      if (row.grade.isNotEmpty) row.grade,
                    ].join(' '),
                    style: type(
                      16,
                      weight: 700,
                      color: duplicate ? muted : ink,
                    ),
                  ),
                  if (row.issuer.isNotEmpty) ...[
                    gap(3),
                    Text(
                      row.issuer,
                      style: type(13, weight: 500, color: muted),
                    ),
                  ],
                  if (info.isNotEmpty) ...[
                    gap(3),
                    Text(info, style: type(13, weight: 500, color: muted)),
                  ],
                  gap(3),
                  Text(
                    row.expires == null
                        ? row.noExpiry
                              ? '만료 없음'
                              : '기간 미입력'
                        : '${stamp(row.expires!)}까지',
                    style: type(13, color: muted, weight: 500),
                  ),
                  if (duplicate ||
                      problem != null ||
                      current.similar(index)) ...[
                    gap(5),
                    Text(
                      duplicate ? '중복 제외' : problem ?? '같은 이름이 있어요 · 확인 후 선택',
                      style: type(13, color: duplicate ? muted : coral),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: '${row.name} 정보 수정',
          onPressed: () => edit(index),
          icon: const Icon(Icons.edit_outlined, color: muted, size: 20),
        ),
      ],
    );
  }
}

class _PasteSheet extends StatefulWidget {
  const _PasteSheet();
  @override
  State<_PasteSheet> createState() => _PasteSheetState();
}

class _PasteSheetState extends State<_PasteSheet> {
  final input = TextEditingController();
  String? error;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void parse() {
    final text = input.text.trim();
    if (text.length > 20000) {
      setState(() => error = '2만 자 이하로 나눠서 붙여넣어 주세요.');
      return;
    }
    if (RegExp(r'\d{6}\s*-?\s*\d{7}|주민등록번호|비밀번호|인증코드').hasMatch(text)) {
      setState(() => error = '주민등록번호나 로그인 정보를 제외하고 붙여넣어 주세요.');
      return;
    }
    final records = parseCertificates(text);
    if (records.isEmpty || records.every((r) => r.name.isEmpty)) {
      setState(() => error = '자격증명을 찾지 못했어요. 자격증명 앞에 ‘자격명’을 붙여 보세요.');
      return;
    }
    if (records.length > 50) {
      setState(() => error = '한 번에 자격증 50건까지 나눠서 가져와 주세요.');
      return;
    }
    Navigator.pop(context, records);
  }

  @override
  Widget build(BuildContext context) => SheetBody(
    '목록 붙여넣기',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '본인 자격증 목록만 붙여넣어 주세요. 이름, 주민등록번호, 인증번호는 빼 주세요.',
          style: type(14, color: muted, weight: 500),
        ),
        gap(16),
        TextField(
          controller: input,
          maxLines: 7,
          minLines: 4,
          autocorrect: false,
          enableSuggestions: false,
          style: type(15),
          decoration: const InputDecoration(
            labelText: '취득 내역',
            hintText: '컴퓨터활용능력 1급 취득일 2025.06.10\n정보처리기사 취득일 2024.05.09',
            alignLabelWithHint: true,
          ),
        ),
        if (error != null) ...[
          gap(12),
          Text(error!, style: type(14, color: coral)),
        ],
      ],
    ),
    footer: FilledButton(onPressed: parse, child: const Text('목록 확인하기')),
  );
}
