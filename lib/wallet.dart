import 'services/reminders.dart';

typedef Json = Map<String, dynamic>;

DateTime day(DateTime date) => DateTime.utc(date.year, date.month, date.day);
DateTime today() => day(DateTime.now().toUtc().add(const Duration(hours: 9)));
DateTime after(DateTime date, int n) => day(date).add(Duration(days: n));
int until(DateTime date, DateTime now) => day(date).difference(day(now)).inDays;
String two(int n) => n.toString().padLeft(2, '0');
String stamp(DateTime date) =>
    '${date.year}.${two(date.month)}.${two(date.day)}';
String dday(int n) => n == 0
    ? 'D-Day'
    : n < 0
    ? 'D+${-n}'
    : 'D-$n';
String newId() => DateTime.now().microsecondsSinceEpoch.toString();

enum Kind {
  tech('국가기술자격'),
  professional('국가전문자격'),
  private('민간자격'),
  language('어학 성적'),
  history('한국사능력검정시험'),
  license('운전면허'),
  global('해외 자격'),
  course('교육 수료'),
  activity('대외활동'),
  award('수상 이력');

  const Kind(this.label);
  final String label;
}

class CatalogItem {
  const CatalogItem(this.name, this.kind, this.issuer, this.url, this.hint);
  final String name, issuer, url, hint;
  final Kind kind;
}

const catalog = [
  CatalogItem(
    '한국사능력검정시험',
    Kind.history,
    '국사편찬위원회',
    'https://www.historyexam.go.kr/',
    '로그인 후 인증서 출력',
  ),
  CatalogItem(
    'SQLD',
    Kind.private,
    '한국데이터산업진흥원',
    'https://www.dataq.or.kr/',
    '마이페이지 → 자격증 관리',
  ),
  CatalogItem(
    '컴퓨터활용능력',
    Kind.tech,
    '대한상공회의소',
    'https://license.korcham.net/kor/mypage/licenseinfo.jsp',
    '마이페이지 → 취득내역 → 자격취득 확인서',
  ),
];

CatalogItem? matchItem(String name) {
  final q = name.replaceAll(' ', '').toLowerCase();
  if (q.startsWith('한능검') || q.contains('한국사능력검정')) return catalog[0];
  if (q.contains('sqld') || q.contains('sql개발자')) return catalog[1];
  if (q.startsWith('컴활') || q.contains('컴퓨터활용능력')) return catalog[2];
  return null;
}

bool validLink(String url) {
  final uri = Uri.tryParse(url);
  return uri != null &&
      uri.scheme == 'https' &&
      uri.host.contains('.') &&
      uri.host
          .split('.')
          .every(
            (part) => RegExp(
              r'^[a-zA-Z0-9](?:[a-zA-Z0-9-]*[a-zA-Z0-9])?$',
            ).hasMatch(part),
          ) &&
      uri.userInfo.isEmpty &&
      !url.contains(RegExp(r'\s'));
}

class Credential {
  const Credential({
    required this.id,
    required this.group,
    required this.name,
    required this.kind,
    this.issuer = '',
    this.number = '',
    this.grade = '',
    this.acquired,
    this.expires,
    this.noExpiry = true,
    this.link = '',
    this.memo = '',
  });
  final String id, group, name, issuer, number, grade, link, memo;
  final Kind kind;
  final DateTime? acquired, expires;
  final bool noExpiry;
  bool expiring(DateTime now) =>
      expires != null &&
      until(expires!, now) >= 0 &&
      until(expires!, now) <= 90;
  bool expired(DateTime now) => expires != null && until(expires!, now) < 0;
  String validity(DateTime now) {
    if (expires == null) return noExpiry ? '만료 없음' : '기간 미입력';
    if (expired(now)) return '기간 만료';
    if (expiring(now)) return dday(until(expires!, now));
    return '${stamp(expires!)}까지';
  }

  Json toJson() => {
    'id': id,
    'group': group,
    'name': name,
    'kind': kind.name,
    'issuer': issuer,
    'number': number,
    'grade': grade,
    'acquired': acquired?.toIso8601String(),
    'expires': expires?.toIso8601String(),
    'noExpiry': noExpiry && expires == null,
    'link': link,
    'memo': memo,
  };
  Credential.fromJson(Json j)
    : id = j['id'],
      group = j['group'],
      name = j['name'],
      kind = Kind.values.byName(j['kind']),
      issuer = j['issuer'],
      number = j['number'],
      grade = j['grade'],
      link = j['link'],
      memo = j['memo'],
      noExpiry = j['noExpiry'] ?? false,
      acquired = j['acquired'] == null ? null : DateTime.parse(j['acquired']),
      expires = j['expires'] == null ? null : DateTime.parse(j['expires']);
}

enum Stage {
  studying('준비 중'),
  taken('응시 완료'),
  passed('합격');

  const Stage(this.label);
  final String label;
}

class Exam {
  const Exam({
    required this.id,
    required this.name,
    required this.date,
    this.open,
    this.close,
    this.stage = Stage.studying,
  });
  final String id, name;
  final DateTime date;
  final DateTime? open, close;
  final Stage stage;
  bool upcoming(DateTime now) =>
      stage == Stage.studying && until(date, now) >= 0;
  String? registration(DateTime now) {
    if (stage != Stage.studying) return null;
    if (open == null) {
      return close != null && until(close!, now) >= 0
          ? '${stamp(close!)} 접수 마감'
          : null;
    }
    if (until(open!, now) > 0) return '${stamp(open!)} 접수 시작';
    if (close == null && until(open!, now) == 0) return '오늘 접수 시작';
    if (close != null && until(close!, now) >= 0) {
      return '접수 중 · ${stamp(close!)} 마감';
    }
    return null;
  }

  Json toJson() => {
    'id': id,
    'name': name,
    'date': date.toIso8601String(),
    'open': open?.toIso8601String(),
    'close': close?.toIso8601String(),
    'stage': stage.name,
  };
  Exam.fromJson(Json j)
    : id = j['id'],
      name = j['name'],
      date = DateTime.parse(j['date']),
      open = j['open'] == null ? null : DateTime.parse(j['open']),
      close = j['close'] == null ? null : DateTime.parse(j['close']),
      stage = Stage.values.byName(j['stage']);
}

class Wallet {
  const Wallet({this.records = const [], this.exams = const []});
  final List<Credential> records;
  final List<Exam> exams;
  // First record in each group is its owner's selected representative.
  List<Credential> get items {
    final seen = <String>{};
    return records.where((c) => seen.add(c.group)).toList();
  }

  List<Credential> history(String group) =>
      records.where((c) => c.group == group).toList()..sort(
        (a, b) => (b.acquired?.millisecondsSinceEpoch ?? 0).compareTo(
          a.acquired?.millisecondsSinceEpoch ?? 0,
        ),
      );
  List<Credential> due(DateTime now) =>
      items.where((c) => c.expiring(now)).toList()
        ..sort((a, b) => a.expires!.compareTo(b.expires!));
  List<Exam> upcoming(DateTime now) =>
      exams.where((e) => e.upcoming(now)).toList()
        ..sort((a, b) => a.date.compareTo(b.date));
  Wallet save(Credential c, {bool primary = false}) {
    final rest = records.where((e) => e.id != c.id).toList();
    final existing = records.indexWhere((e) => e.id == c.id);
    if (primary || !rest.any((e) => e.group == c.group)) {
      rest.insert(primary || existing < 0 ? 0 : existing, c);
    } else {
      rest.insert(existing < 0 ? rest.length : existing, c);
    }
    return Wallet(records: rest, exams: exams);
  }

  Wallet remove(String id) =>
      Wallet(records: records.where((c) => c.id != id).toList(), exams: exams);
  Wallet saveExam(Exam e) =>
      Wallet(records: records, exams: [e, ...exams.where((x) => x.id != e.id)]);
  Wallet removeExam(String id) =>
      Wallet(records: records, exams: exams.where((e) => e.id != id).toList());
  List<AlertEvent> get events => [
    for (final c in items)
      if (c.expires != null)
        for (final n in [90, 30, 7])
          AlertEvent(
            after(c.expires!, -n),
            '자격증 만료 $n일 전',
            '${c.name} · ${stamp(c.expires!)}까지 유효해요.',
          ),
    for (final e in exams)
      if (e.stage == Stage.studying) ...[
        if (e.open != null)
          AlertEvent(e.open!, '오늘 접수 시작', '${e.name} 시험 접수가 시작돼요.'),
        if (e.close != null && e.close != e.open)
          AlertEvent(e.close!, '오늘 접수 마감', '${e.name} 접수 마감 시간을 확인하세요.'),
      ],
  ]..sort((a, b) => a.date.compareTo(b.date));
  Json toJson() => {
    'version': 1,
    'records': [for (final r in records) r.toJson()],
    'exams': [for (final e in exams) e.toJson()],
  };
  factory Wallet.fromJson(Json j) {
    if (j['version'] != 1) throw const FormatException('지원하지 않는 버전');
    return Wallet(
      records: [for (final r in j['records']) Credential.fromJson(r)],
      exams: [for (final e in j['exams']) Exam.fromJson(e)],
    );
  }
  factory Wallet.sample(DateTime now) => Wallet(
    records: [
      Credential(
        id: 'toeic',
        group: 'toeic',
        name: 'TOEIC',
        kind: Kind.language,
        grade: '885점',
        issuer: '한국TOEIC위원회',
        acquired: after(now, -698),
        expires: after(now, 32),
      ),
      for (final (i, item) in catalog.indexed)
        Credential(
          id: '$i',
          group: '$i',
          name: item.name,
          kind: item.kind,
          grade: ['1급', '합격', '2급'][i],
          issuer: item.issuer,
          link: item.url,
          acquired: after(now, -115 * (i + 1)),
          expires: i == 1 ? after(now, 500) : null,
          number: 'EXAMPLE-000$i',
        ),
      Credential(
        id: 'previous',
        group: 'toeic',
        name: 'TOEIC',
        kind: Kind.language,
        grade: '810점',
        issuer: '한국TOEIC위원회',
        acquired: after(now, -800),
        expires: after(now, -70),
      ),
    ],
    exams: [
      Exam(
        id: 'a',
        name: '정보처리기사 필기',
        date: after(now, 12),
        open: after(now, -2),
        close: after(now, 2),
      ),
      Exam(
        id: 'b',
        name: 'OPIc',
        date: after(now, 26),
        open: after(now, 7),
        close: after(now, 24),
      ),
    ],
  );
}
