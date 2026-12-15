import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'design.dart';
import 'wallet.dart';
import 'services/scan.dart';

Future<T?> sheet<T>(BuildContext context, Widget child) => showDialog<T>(
  context: context,
  barrierColor: const Color(0x65101c35),
  builder: (ctx) => Dialog(
    clipBehavior: Clip.antiAlias,
    insetPadding: EdgeInsets.all(wide(ctx) ? 32 : 12),
    constraints: const BoxConstraints(maxWidth: 496),
    child: child,
  ),
);

class SheetBody extends StatelessWidget {
  const SheetBody(this.title, this.content, {super.key, this.footer});
  final String title;
  final Widget content;
  final Widget? footer;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(23, 13, 10, 6),
        child: Row(
          children: [
            Expanded(child: Text(title, style: type(21, weight: 750))),
            IconButton(
              tooltip: '닫기',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded, color: muted),
            ),
          ],
        ),
      ),
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
          child: content,
        ),
      ),
      if (footer != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
          child: SizedBox(width: double.infinity, child: footer),
        ),
    ],
  );
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String info,
  String action, {
  bool danger = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: type(20, weight: 700)),
        content: Text(info, style: type(15, color: muted, weight: 500)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              action,
              style: type(15, color: danger ? Colors.red : blue, weight: 700),
            ),
          ),
        ],
      ),
    ) ??
    false;

void message(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        width: wide(context) ? 390 : null,
        elevation: 0,
        duration: const Duration(seconds: 2),
      ),
    );
}

Future<void> visit(BuildContext ctx, String link) async {
  try {
    if (validLink(link) &&
        await launchUrl(
          Uri.parse(link),
          mode: LaunchMode.externalApplication,
        )) {
      return;
    }
  } catch (_) {}
  if (ctx.mounted) message(ctx, '링크를 열 수 없어요. 발급처 주소를 확인해 주세요.');
}

typedef AddChoice = ({bool lookup, BatchScan? batch});

class RegistrationActions extends StatefulWidget {
  const RegistrationActions({super.key, required this.onCreate});
  final ValueChanged<AddChoice> onCreate;
  @override
  State<RegistrationActions> createState() => _RegistrationActionsState();
}

class _RegistrationActionsState extends State<RegistrationActions> {
  String? error;
  bool busy = false;
  Future<void> recognize() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await scanCertificates(cancelled: () => !mounted);
      if (!mounted || result == null) return;
      if (result.records.isEmpty) {
        throw const ScanException(
          '자격증을 읽지 못했어요. 선명한 이미지나 잠기지 않은 PDF를 선택해 주세요.',
        );
      }
      widget.onCreate((lookup: false, batch: result));
    } on ScanException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (busy) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          gap(12),
          Text('기기에서 자격증을 읽고 있어요', style: type(15)),
        ],
      );
    }
    const padding = EdgeInsets.symmetric(horizontal: 10);
    final manual = FilledButton.tonalIcon(
      onPressed: () => widget.onCreate((lookup: false, batch: null)),
      style: FilledButton.styleFrom(
        padding: padding,
        backgroundColor: soft,
        foregroundColor: blue,
      ),
      icon: const Icon(Icons.edit_outlined, size: 19),
      label: const Text('직접 입력'),
    );
    final scan = FilledButton.tonalIcon(
      onPressed: recognize,
      style: FilledButton.styleFrom(
        padding: padding,
        backgroundColor: soft,
        foregroundColor: blue,
      ),
      icon: const Icon(Icons.document_scanner_outlined, size: 19),
      label: const Text('사진 · PDF에서 읽기'),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => widget.onCreate((lookup: true, batch: null)),
          icon: const Icon(Icons.account_balance_outlined, size: 19),
          label: const Text('기관 조회 · 일괄 등록'),
        ),
        gap(9),
        LayoutBuilder(
          builder: (ctx, box) {
            if (box.maxWidth <
                300 * MediaQuery.textScalerOf(ctx).scale(15) / 15) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [manual, gap(9), scan],
              );
            }
            return Row(
              children: [
                Expanded(flex: 2, child: manual),
                gap(10),
                Expanded(flex: 3, child: scan),
              ],
            );
          },
        ),
        if (error != null) ...[
          gap(12),
          Text(error!, style: type(14, color: coral)),
        ],
      ],
    );
  }
}

class DateInput extends StatelessWidget {
  const DateInput(
    this.label,
    this.value,
    this.update, {
    super.key,
    this.empty = '날짜 선택',
    this.last,
    this.required = false,
  });
  final String label, empty;
  final DateTime? value, last;
  final ValueChanged<DateTime?> update;
  final bool required;
  @override
  Widget build(BuildContext context) {
    Future<void> pick() async {
      final limit = last ?? DateTime.utc(2150);
      final initial = value ?? today();
      final date = await showDatePicker(
        context: context,
        initialDate: initial.isAfter(limit) || initial.year < 1900
            ? today()
            : initial,
        firstDate: DateTime.utc(1900),
        lastDate: limit,
        currentDate: today(),
        helpText: label,
      );
      if (date != null && context.mounted) update(day(date));
    }

    return Material(
      color: canvas,
      borderRadius: rounded(13),
      child: InkWell(
        onTap: pick,
        borderRadius: rounded(13),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 7, 6, 7),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: type(12, color: muted, weight: 500)),
                    gap(3),
                    Text(
                      value == null ? empty : stamp(value!),
                      style: type(15),
                    ),
                  ],
                ),
              ),
              if (value != null && !required)
                IconButton(
                  tooltip: '$label 지우기',
                  onPressed: () => update(null),
                  icon: const Icon(Icons.clear, size: 19, color: muted),
                )
              else
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.calendar_today_outlined,
                    size: 19,
                    color: muted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget field(
  TextEditingController controller,
  String label, {
  String? hint,
  int max = 100,
  bool multi = false,
  ValueChanged<String>? changed,
}) => TextField(
  controller: controller,
  maxLength: max,
  onChanged: changed,
  autocorrect: false,
  enableSuggestions: false,
  style: type(16),
  maxLines: multi ? 3 : 1,
  textInputAction: multi ? TextInputAction.newline : TextInputAction.next,
  decoration: InputDecoration(
    labelText: label,
    hintText: hint,
    counterText: '',
  ),
);

typedef RecordChange = ({Credential record, bool primary});

const qnetUrl = 'https://www.q-net.or.kr/qlf002.do?gId=&gSite=Q.&id=qlf00201';

// Both registration paths use the same suggested fields. Only trusted
// directory addresses are offered as links, never URLs from a document.
Credential scannedRecord(ScanResult scan, String id) {
  final match = matchItem(scan.name);
  final issuer = match?.issuer ?? scan.issuer;
  final kind =
      match?.kind ??
      switch (scan.name) {
        'TOEIC' || 'TOEIC Speaking' || 'TOEFL' || 'OPIc' => Kind.language,
        '운전면허증' => Kind.license,
        'ADsP' || 'ADP' || 'SQLP' || '무역영어' => Kind.private,
        _ => Kind.tech,
      };
  final link =
      match?.url ??
      switch (issuer) {
        '한국산업인력공단' => qnetUrl,
        '대한상공회의소' => catalog[2].url,
        '한국데이터산업진흥원' => catalog[1].url,
        _ => '',
      };
  return Credential(
    id: id,
    group: id,
    name: match?.name ?? scan.name,
    kind: kind,
    issuer: issuer,
    number: scan.number,
    grade: scan.grade,
    acquired: scan.acquired,
    expires: scan.expires,
    noExpiry: false,
    link: link,
  );
}

class RecordForm extends StatefulWidget {
  const RecordForm({
    super.key,
    this.original,
    this.parent,
    this.scan,
    this.draft = false,
  });
  final Credential? original, parent;
  final ScanResult? scan;
  final bool draft;
  @override
  State<RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends State<RecordForm> {
  final name = TextEditingController(),
      issuer = TextEditingController(),
      number = TextEditingController(),
      grade = TextEditingController(),
      link = TextEditingController(),
      memo = TextEditingController();
  late Kind kind;
  DateTime? acquired, expires;
  String? error;
  bool primary = false;
  bool noExpiry = false;

  @override
  void initState() {
    super.initState();
    final old =
        widget.original ??
        (widget.scan == null ? null : scannedRecord(widget.scan!, ''));
    final base = old ?? widget.parent;
    name.text = base?.name ?? '';
    issuer.text = base?.issuer ?? '';
    kind = base?.kind ?? Kind.tech;
    number.text = old?.number ?? '';
    grade.text = old?.grade ?? '';
    acquired = old?.acquired;
    expires = old?.expires;
    noExpiry = expires == null && (old?.noExpiry ?? false);
    link.text = base?.link ?? '';
    memo.text = old?.memo ?? '';
  }

  @override
  void dispose() {
    for (final c in [name, issuer, number, grade, link, memo]) {
      c.dispose();
    }
    super.dispose();
  }

  void save() {
    String? problem;
    if (name.text.trim().isEmpty) {
      problem = '자격증명을 입력해 주세요.';
    } else if (acquired != null && until(acquired!, today()) > 0) {
      problem = '취득일은 오늘까지 선택할 수 있어요.';
    } else if (acquired != null &&
        expires != null &&
        until(expires!, acquired!) < 0) {
      problem = '유효기간은 취득일 이후여야 해요.';
    } else if (link.text.trim().isNotEmpty && !validLink(link.text.trim())) {
      problem = '발급 링크는 https://로 시작하는 주소를 입력해 주세요.';
    }
    if (problem != null) {
      setState(() => error = problem);
      return;
    }
    final id = widget.original?.id ?? newId();
    final c = Credential(
      id: id,
      group: widget.original?.group ?? widget.parent?.group ?? id,
      name: name.text.trim(),
      issuer: issuer.text.trim(),
      grade: grade.text.trim(),
      number: number.text.trim(),
      acquired: acquired,
      expires: expires,
      noExpiry: noExpiry,
      kind: kind,
      link: link.text.trim(),
      memo: memo.text.trim(),
    );
    Navigator.pop(context, (record: c, primary: primary));
  }

  @override
  Widget build(BuildContext context) {
    final isResult = widget.parent != null;
    final title = widget.draft
        ? '가져올 정보 수정'
        : widget.original != null
        ? '기록 수정'
        : isResult
        ? '응시 이력 추가'
        : widget.scan != null
        ? '인식 결과 확인'
        : '자격증 등록';
    final p = matchItem(name.text);
    return SheetBody(
      title,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.scan != null) ...[
            Text(
              '인식한 정보를 확인하고 수정해 주세요. 원본은 지갑에 저장되지 않아요.',
              style: type(14, color: muted),
            ),
            gap(16),
          ],
          field(
            name,
            '자격증명 *',
            changed: (value) {
              final item = matchItem(value);
              if (item != null &&
                  ((link.text.isEmpty && issuer.text.isEmpty) ||
                      catalog.any(
                        (v) =>
                            v.url == link.text &&
                            v.issuer == issuer.text &&
                            v != item,
                      ))) {
                link.text = item.url;
                issuer.text = item.issuer;
                kind = item.kind;
              } else if (item == null &&
                  catalog.any(
                    (v) => v.url == link.text && v.issuer == issuer.text,
                  )) {
                link.clear();
                issuer.clear();
              }
              setState(() {});
            },
          ),
          gap(12),
          DropdownButtonFormField<Kind>(
            key: ValueKey(kind),
            isExpanded: true,
            initialValue: kind,
            decoration: const InputDecoration(labelText: '분류'),
            style: type(16),
            items: [
              for (final k in Kind.values)
                DropdownMenuItem(value: k, child: Text(k.label)),
            ],
            onChanged: (v) => setState(() => kind = v!),
          ),
          gap(12),
          field(grade, '등급 또는 점수', hint: '예) 1급, 850점'),
          gap(12),
          DateInput(
            kind == Kind.language ? '응시일' : '취득일',
            acquired,
            (v) => setState(() => acquired = v),
            last: today(),
          ),
          gap(12),
          Row(
            children: [
              Expanded(
                child: DateInput(
                  '유효기간',
                  expires,
                  (v) => setState(() {
                    expires = v;
                    noExpiry = false;
                  }),
                  empty: noExpiry ? '만료 없음' : '날짜 선택',
                ),
              ),
              if (expires == null) ...[
                gap(10),
                FilterChip(
                  label: Text(
                    '만료 없음',
                    style: type(14, color: noExpiry ? blue : muted),
                  ),
                  showCheckmark: false,
                  selectedColor: soft,
                  side: BorderSide(color: noExpiry ? blue : border),
                  selected: noExpiry,
                  onSelected: (v) => setState(() => noExpiry = v),
                ),
              ],
            ],
          ),
          gap(12),
          field(issuer, '발급기관'),
          gap(12),
          field(number, '자격번호'),
          gap(12),
          field(link, '발급 링크', max: 1200, hint: 'https://'),
          gap(12),
          if (p != null) ...[
            TextButton.icon(
              onPressed: () => visit(context, p.url),
              icon: const Icon(Icons.open_in_new_rounded, size: 17),
              label: Text('${p.issuer}에서 확인'),
            ),
            gap(12),
          ],
          field(memo, '메모', multi: true, max: 500),
          if (isResult)
            CheckboxListTile(
              value: primary,
              onChanged: (v) => setState(() => primary = v!),
              contentPadding: EdgeInsets.zero,
              title: Text('대표 성적으로 설정', style: type(15)),
            ),
        ],
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) ...[
            Text(error!, style: type(14, color: coral)),
            gap(8),
          ],
          FilledButton(
            onPressed: save,
            child: Text(widget.draft ? '수정 반영' : '저장하기'),
          ),
        ],
      ),
    );
  }
}

class ExamForm extends StatefulWidget {
  const ExamForm({super.key, this.old});
  final Exam? old;
  @override
  State<ExamForm> createState() => _ExamFormState();
}

class _ExamFormState extends State<ExamForm> {
  late final name = TextEditingController(text: widget.old?.name);
  late DateTime? date = widget.old?.date,
      open = widget.old?.open,
      close = widget.old?.close;
  late Stage stage = widget.old?.stage ?? Stage.studying;
  String? error;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  void save() {
    String? problem;
    if (name.text.trim().isEmpty || date == null) {
      problem = '시험명과 시험일을 입력해 주세요.';
    } else if (open != null && close != null && close!.isBefore(open!)) {
      problem = '접수 시작일과 마감일 순서를 확인해 주세요.';
    } else if ((close ?? open)?.isAfter(date!) == true) {
      problem = '접수 기간이 시험일보다 늦어요.';
    }
    if (problem != null) {
      setState(() => error = problem);
      return;
    }
    Navigator.pop(
      context,
      Exam(
        id: widget.old?.id ?? newId(),
        name: name.text.trim(),
        date: date!,
        open: open,
        close: close,
        stage: stage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SheetBody(
    widget.old == null ? '시험 일정 추가' : '시험 일정 수정',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        field(name, '시험명 *'),
        gap(12),
        DateInput(
          '시험일 *',
          date,
          (v) => setState(() => date = v),
          required: true,
        ),
        gap(12),
        DropdownButtonFormField<Stage>(
          initialValue: stage,
          style: type(16),
          decoration: const InputDecoration(labelText: '진행 상태'),
          items: [
            for (final s in Stage.values)
              DropdownMenuItem(value: s, child: Text(s.label)),
          ],
          onChanged: (s) => stage = s!,
        ),
        gap(22),
        Text('접수 기간', style: type(16, weight: 700)),
        gap(10),
        DateInput('접수 시작일', open, (v) => setState(() => open = v)),
        gap(12),
        DateInput('접수 마감일', close, (v) => setState(() => close = v)),
        if (widget.old != null) ...[
          gap(10),
          TextButton(
            onPressed: () async {
              if (await confirm(
                    context,
                    '이 일정을 삭제할까요?',
                    name.text,
                    '삭제',
                    danger: true,
                  ) &&
                  context.mounted) {
                Navigator.pop(context, 'delete');
              }
            },
            child: const Text('일정 삭제', style: TextStyle(color: Colors.red)),
          ),
        ],
        if (error != null) ...[
          gap(12),
          Text(error!, style: type(14, color: coral)),
        ],
      ],
    ),
    footer: FilledButton(onPressed: save, child: const Text('저장하기')),
  );
}
