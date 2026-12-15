import 'package:material_ui/material_ui.dart';
import 'design.dart';
import 'forms.dart';
import 'wallet.dart';

enum RecordAction { edit, remove, add, select }

typedef Selection = ({RecordAction action, Credential record});

class Details extends StatefulWidget {
  const Details(this.wallet, this.initial, {super.key});
  final Wallet wallet;
  final Credential initial;
  @override
  State<Details> createState() => _DetailsState();
}

class _DetailsState extends State<Details> {
  late Credential current = widget.initial;
  bool reveal = false;
  void done(RecordAction action) =>
      Navigator.pop(context, (action: action, record: current));
  Widget row(String key, String value, {Widget? action}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        SizedBox(
          width: 86,
          child: Text(key, style: type(14, color: muted, weight: 500)),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? '미입력' : value,
            textAlign: TextAlign.end,
            style: type(15),
          ),
        ),
        ?action,
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final c = current;
    final main = widget.wallet.items.firstWhere((e) => e.group == c.group);
    final all = widget.wallet.history(c.group);
    final item = matchItem(c.name);
    final url = c.link.isNotEmpty ? c.link : item?.url ?? '';
    final hide = c.number.isNotEmpty && !reveal;
    final issued = c.kind == Kind.language ? '응시일' : '취득일';
    return SheetBody(
      '자격증 상세',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CategoryIcon(c.name, c.kind, size: 52),
              gap(14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.name, style: type(20, weight: 750)),
                    Text(c.kind.label, style: type(13, color: muted)),
                  ],
                ),
              ),
            ],
          ),
          gap(20),
          line,
          gap(10),
          row('발급기관', c.issuer),
          row('등급 · 점수', c.grade),
          row(
            '자격번호',
            hide ? '•••• ••••' : c.number,
            action: c.number.isEmpty
                ? null
                : IconButton(
                    onPressed: () => setState(() => reveal = !reveal),
                    tooltip: reveal ? '번호 가리기' : '번호 보기',
                    icon: Icon(
                      hide
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 19,
                      color: muted,
                    ),
                  ),
          ),
          row(issued, c.acquired == null ? '' : stamp(c.acquired!)),
          row(
            '유효기간',
            c.expires == null
                ? (c.noExpiry ? '만료 없음' : '미입력')
                : '${stamp(c.expires!)}까지',
          ),
          if (c.memo.isNotEmpty) row('메모', c.memo),
          if (validLink(url)) ...[
            gap(14),
            FilledButton.tonalIcon(
              onPressed: () => visit(context, url),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('발급기관에서 확인'),
            ),
            gap(7),
            Text(
              item != null && url == item.url ? item.hint : Uri.parse(url).host,
              style: type(13, color: muted, weight: 500),
              textAlign: TextAlign.center,
            ),
          ],
          gap(20),
          line,
          gap(7),
          Row(
            children: [
              Expanded(
                child: Text(
                  '응시 이력 ${all.length}건',
                  style: type(16, weight: 700),
                ),
              ),
              TextButton(
                onPressed: () => done(RecordAction.add),
                child: const Text('이력 추가'),
              ),
            ],
          ),
          for (final entry in all)
            InkWell(
              onTap: () => setState(() {
                current = entry;
                reveal = false;
              }),
              borderRadius: rounded(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: entry.id == c.id ? soft : null,
                  borderRadius: rounded(12),
                ),
                child: Row(
                  children: [
                    Text(
                      entry.acquired == null
                          ? '날짜 미입력'
                          : stamp(entry.acquired!),
                      style: type(14, color: muted),
                    ),
                    gap(10),
                    Expanded(
                      child: Text(
                        entry.grade.isEmpty ? '기록' : entry.grade,
                        style: type(15),
                      ),
                    ),
                    if (entry.id == main.id)
                      Text('대표', style: type(13, color: blue, weight: 700)),
                  ],
                ),
              ),
            ),
          if (c.id != main.id)
            TextButton(
              onPressed: () => done(RecordAction.select),
              child: const Text('이 기록을 대표 성적으로 설정'),
            ),
        ],
      ),
      footer: Row(
        children: [
          TextButton(
            onPressed: () => done(RecordAction.remove),
            child: Text('기록 삭제', style: type(14, color: coral)),
          ),
          gap(18),
          Expanded(
            child: FilledButton(
              onPressed: () => done(RecordAction.edit),
              child: const Text('수정하기'),
            ),
          ),
        ],
      ),
    );
  }
}

class Alerts extends StatelessWidget {
  const Alerts(this.wallet, this.now, {super.key});
  final Wallet wallet;
  final DateTime now;
  @override
  Widget build(BuildContext context) {
    final due = wallet.due(now);
    final open = wallet
        .upcoming(now)
        .where((e) => e.registration(now) != null)
        .toList();
    return SheetBody(
      '알림',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (due.isEmpty && open.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 38),
                child: Text('예정된 알림이 없어요.', style: type(16, color: muted)),
              ),
            ),
          if (due.isNotEmpty)
            Text('90일 이내 만료 예정', style: type(14, color: muted)),
          for (final c in due)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(c.name, style: type(16)),
              subtitle: Text(
                '${stamp(c.expires!)}까지 유효',
                style: type(14, color: muted),
              ),
              trailing: Text(
                c.validity(now),
                style: type(16, color: coral, weight: 700),
              ),
              onTap: () => Navigator.pop(context, c),
            ),
          if (open.isNotEmpty) ...[
            gap(12),
            Text('시험 접수', style: type(14, color: muted)),
          ],
          for (final e in open)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(e.name, style: type(16)),
              subtitle: Text(
                e.registration(now)!,
                style: type(14, color: blue),
              ),
              onTap: () => Navigator.pop(context, e),
            ),
        ],
      ),
    );
  }
}
