import '../wallet.dart' show matchItem;

class ScanResult {
  const ScanResult({
    this.name = '',
    this.issuer = '',
    this.number = '',
    this.grade = '',
    this.acquired,
    this.expires,
  });

  final String name, issuer, number, grade;
  final DateTime? acquired, expires;

  bool get isEmpty =>
      name.isEmpty &&
      issuer.isEmpty &&
      number.isEmpty &&
      grade.isEmpty &&
      acquired == null &&
      expires == null;
}

// Do not guess an award date from the first date on a certificate. It could
// be the owner's date of birth or the date a duplicate was printed.
const _date = r'((?:19|20)\d{2})[년./-](\d{1,2})[월./-](\d{1,2})(?!\d)일?';

// Keep a finite list instead of matching arbitrary text before "기사" or
// "기능사", which can include a person's name or address in a screenshot.
const _titles = <String, String>{
  '한국사능력검정시험': '한국사능력검정시험',
  '한국사능력검정': '한국사능력검정시험',
  '한능검': '한국사능력검정시험',
  '컴퓨터활용능력': '컴퓨터활용능력',
  '컴활': '컴퓨터활용능력',
  '워드프로세서': '워드프로세서',
  '유통관리사': '유통관리사',
  '전산회계운용사': '전산회계운용사',
  '무역영어': '무역영어',
  'SQL개발자': 'SQLD',
  'SQLD': 'SQLD',
  'SQL전문가': 'SQLP',
  'SQLP': 'SQLP',
  '데이터분석준전문가': 'ADsP',
  'ADSP': 'ADsP',
  '데이터분석전문가': 'ADP',
  'ADP': 'ADP',
  'TOEICSPEAKING': 'TOEIC Speaking',
  'TOEIC': 'TOEIC',
  'TOEFL': 'TOEFL',
  'OPIC': 'OPIc',
  '운전면허증': '운전면허증',
};
const _national = [
  '전기공사',
  '전기',
  '정보처리',
  '빅데이터분석',
  '정보기기운용',
  '사무자동화',
  '산업안전',
  '산업위생관리',
  '건설안전',
  '건설기계설비',
  '공조냉동기계',
  '에너지관리',
  '일반기계',
  '컴퓨터응용가공',
  '기계설계',
  '건축',
  '실내건축',
  '토목',
  '조경',
  '시각디자인',
  '웹디자인개발',
  '웹디자인',
  '컴퓨터그래픽스운용',
  '전자',
  '화공',
  '화학분석',
  '위험물',
  '대기환경',
  '수질환경',
  '폐기물처리',
  '자동차정비',
  '소방설비',
  '품질경영',
  '식품',
  '한식조리',
  '중식조리',
  '양식조리',
  '일식조리',
  '제과',
  '제빵',
  '지게차운전',
  '굴착기운전',
  '용접',
  '환경',
  '전자계산기조직응용',
];
final _title = RegExp(
  '(?:${_national.join('|')})(?:산업기사|기사|기능사|기능장|기술사)(?:\\((?:전기|기계)(?:분야)?\\))?'
  '|${_titles.keys.join('|')}',
  caseSensitive: false,
);

String _normalize(String raw) => raw
    .replaceAll(RegExp(r'\r\n?'), '\n')
    .replaceAll(RegExp(r'[ \t\u00a0\u200b\u3000]'), '')
    .replaceAll(RegExp(r'\n+'), '\n')
    .replaceAll(RegExp('[‐‑–—−]'), '-');

String _titleName(String value) => _titles[value.toUpperCase()] ?? value;

String _issuer(String title) {
  final known = matchItem(title);
  if (known != null) return known.issuer;
  if (const ['워드프로세서', '전산회계운용사', '유통관리사', '무역영어'].contains(title)) {
    return '대한상공회의소';
  }
  if (const ['SQLP', 'ADsP', 'ADP', '빅데이터분석기사'].contains(title)) {
    return '한국데이터산업진흥원';
  }
  if (!_titles.containsValue(title) &&
      _title.matchAsPrefix(title)?.end == title.length) {
    return '한국산업인력공단';
  }
  return '';
}

DateTime? _labeledDate(String text, String label) {
  final match = RegExp(
    '(?:$label)[:：]?$_date',
    caseSensitive: false,
  ).firstMatch(text);
  if (match == null) return null;
  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final date = DateTime.utc(year, month, day);
  return date.month == month && date.day == day ? date : null;
}

String _capture(String text, String pattern) =>
    RegExp(pattern, caseSensitive: false).firstMatch(text)?[1]?.trim() ?? '';

String _field(String lines, String labels) {
  final value = _capture(
    lines,
    '(?:^|\\n)(?:$labels)[:：]?\\n?([^\\n]{2,60})(?=\\n|\$)',
  );
  if (value.contains(
    RegExp(
      r'성명|이름|생년월일|주민|주소|전화|번호|연락처|이메일|@|https?:|\d{6}|취득일|합격일|유효기|발급기관|^등급',
    ),
  )) {
    return '';
  }
  return value;
}

const _label = r'자격증?명|(?:자격)?종목명?|시험명|과정명';
final _nameColumn = RegExp('^(?:$_label)\$');
final _titlePrefix = RegExp('^(?:$_label)\\s*[:：]?\\s*');
final _nextField = RegExp(
  r'[|│\t;,]|(?:자격증?|인증서?|등록|면허|수료|합격)\s*번호|'
  r'(?:자격|최종|필기)?(?:취득|합격|시험|시행|수료|만료|발급|인증)\s*일|'
  r'유효\s*기[간한]|등급|점수|총점|(?:발급|발행|주관|시행)\s*기관|'
  r'성명|소지자|이름|생년|주민|주소|전화|연락처|이메일',
);
const _maxDrafts = 51; // Caller rejects the whole import if more than 50.
final _valueColumn = RegExp(
  r'^(?:자격증?번호|인증번호|자격취득일자?|취득일자?|최종합격일자?|합격일자?|유효기간|만료일|등급|점수|발급기관)$',
);

// Preserve words in a custom title and stop before any inline data fields.
// A labeled row is its own record even when its number looks like a title.
String? _explicitTitle(String row) {
  final prefix = _titlePrefix.matchAsPrefix(row);
  if (prefix == null || prefix.end == row.length) return null;
  final rest = row.substring(prefix.end);
  final title = rest
      .substring(0, _nextField.firstMatch(rest)?.start ?? rest.length)
      .trim();
  if (title.isEmpty ||
      title.length > 60 ||
      !RegExp(r'[가-힣a-zA-Z]').hasMatch(title) ||
      title.contains(
        RegExp(r'[@:：]|\d{6}|\d{2,4}[-./]\d{1,2}[-./]\d{1,2}|번호'),
      )) {
    return '';
  }
  final compact = _normalize(title);
  final known = _title.matchAsPrefix(compact);
  if (known != null &&
      RegExp(
        r'^(?:[1-9]급|\((?:SQLD|SQLP|ADsP|ADP)\))?$',
        caseSensitive: false,
      ).hasMatch(compact.substring(known.end))) {
    return _titleName(known[0]!);
  }
  return title;
}

// A copy from a table can contain several dates, including the written
// exam date. Map explicit columns, ignoring all personal data columns.
Iterable<String?> _rows(String raw) sync* {
  List<String>? columns;
  final delimiter = RegExp(r'\t|[|│]');
  for (final row in raw.split(RegExp(r'\r\n?|\n'))) {
    final line = row.trim();
    if (line.isEmpty) continue;
    final separated = delimiter.hasMatch(line);
    final values = line.split(separated ? delimiter : RegExp(r'\s+'));
    final cells = values.map(_normalize).toList();
    if (cells.any(_nameColumn.hasMatch) &&
        cells.any(_valueColumn.hasMatch) &&
        !_title.hasMatch(_normalize(line)) &&
        !RegExp('[:：]').hasMatch(line) &&
        cells.every((v) => !RegExp(r'\d').hasMatch(v))) {
      if (cells.any(
        (cell) => const ['이름', '성명', '생년월일', '주민등록번호'].contains(cell),
      )) {
        // Reject a roster of people, even when its column order is unknown.
        yield null;
        return;
      }
      columns = cells;
      continue;
    }
    if (columns != null) {
      final titleIndex = columns.indexWhere(_nameColumn.hasMatch);
      if (!separated && cells.length > columns.length) {
        final end = titleIndex + cells.length - columns.length + 1;
        final words = cells.sublist(titleIndex, end);
        if (words.every(
          (s) => RegExp(r'^(?:[가-힣a-zA-Z]+|[1-9]급)$').hasMatch(s),
        )) {
          cells.replaceRange(titleIndex, end, [words.join(' ')]);
        }
      }
      if (cells.length == columns.length) {
        final title = separated ? values[titleIndex].trim() : cells[titleIndex];
        if (title.isEmpty) continue;
        yield '자격명: $title';
        for (final (i, label) in columns.indexed) {
          if (_valueColumn.hasMatch(label) && cells[i].isNotEmpty) {
            yield '$label:${cells[i]}';
          }
        }
        continue;
      }
    }
    yield line;
  }
}

Iterable<RegExpMatch> _markers(String line) sync* {
  RegExpMatch? previous;
  for (final hit in _title.allMatches(line)) {
    final name = _titleName(hit[0]!);
    // SQLD-1234 is an identifier, not a second header. A title and its
    // abbreviation on the same line "SQL 개발자 (SQLD)" are one record.
    if (const ['SQLD', 'SQLP', 'ADsP', 'ADP'].contains(name) &&
        RegExp(r'-?\d').matchAsPrefix(line, hit.end) != null) {
      continue;
    }
    if (previous != null &&
        _titleName(previous[0]!) == name &&
        hit.start - previous.end <= 1) {
      continue;
    }
    previous = hit;
    yield hit;
  }
}

/// Group recognized titles with their own labeled fields. Return no draft
/// for mixed-owner material and never infer personal fields from unlabeled
/// dates or numeric strings. A single document can still be partially read.
List<ScanResult> parseCertificates(String raw) {
  if (raw.trim().isEmpty || raw.length > 100000) return [];
  final text = _normalize(raw);
  final people = RegExp(
    r'(?:성명|이름|소지자)[:：]?([가-힣]{2,5}?)(?=\n|$|[|│,·]|자격|취득|생년)',
  ).allMatches(text).map((m) => m[1]).toSet();
  final birthDates = RegExp(
    r'생년월일[:：]?([0-9년월일./-]+)',
  ).allMatches(text).map((m) => m[1]).toSet();
  if (people.length > 1 || birthDates.length > 1) return [];
  // Keep explicit blocks apart even when the number precedes the title.
  final blocks = raw.trim().split(RegExp(r'\r?\n\s*\r?\n'));
  if (blocks.length > 1 &&
      blocks.every(
        (b) => _markers(_normalize(b)).isNotEmpty || _titlePrefix.hasMatch(b),
      )) {
    return blocks.expand(parseCertificates).take(_maxDrafts).toList();
  }
  final parts = <(String, StringBuffer)>[];
  final intro = StringBuffer();
  var detached = false;
  for (final row in _rows(raw)) {
    if (parts.length >= _maxDrafts) break;
    if (row == null) return [];
    final line = _normalize(row);
    if (line.isEmpty) continue;
    final explicit = _explicitTitle(row);
    if (explicit != null) {
      detached = explicit.isEmpty;
      if (!detached) parts.add((explicit, StringBuffer()..writeln(line)));
      continue;
    }
    // An ID or issuer can contain the letters of another credential.
    final label = _nextField.firstMatch(line);
    final markers = label?.start == 0
        ? <RegExpMatch>[]
        : _markers(line).take(_maxDrafts - parts.length).toList();
    if (markers.isEmpty) {
      final title = _field(line, _label);
      if (title.isNotEmpty) {
        parts.add((title, StringBuffer()..writeln(line)));
        detached = false;
      } else if (parts.isNotEmpty &&
          ((label != null && label.start > 0) ||
              RegExp(
                r'^(?:시각디자인|[A-Z]{2,12}-[A-Z0-9]{2,12})$',
              ).hasMatch(line))) {
        // An unrecognized row with its own data cannot extend the last card.
        detached = true;
      } else if (!detached) {
        (parts.isEmpty ? intro : parts.last.$2).writeln(line);
      }
      continue;
    }
    detached = false;
    for (final (i, hit) in markers.indexed) {
      final start = i == 0 ? 0 : hit.start;
      final end = i + 1 == markers.length ? line.length : markers[i + 1].start;
      final section = line.substring(start, end);
      parts.add((_titleName(hit[0]!), StringBuffer()..writeln(section)));
    }
  }
  if (parts.isEmpty && detached) return [];
  if (parts.length <= 1) {
    final draft = parts.isEmpty
        ? parseCertificate(raw)
        : _record(
            intro.toString() + parts.single.$2.toString(),
            parts.single.$1,
          );
    return draft.isEmpty ? [] : [draft];
  }
  // In a flattened, number-first list it is ambiguous whether the next set
  // of fields belongs above or below a title. Keep only unambiguous rows.
  final prefix = _record(intro.toString(), '');
  final ambiguous =
      prefix.number.isNotEmpty ||
      prefix.acquired != null ||
      prefix.expires != null;
  return [
    for (final (name, body) in parts)
      _record(
        ambiguous ? body.toString().split('\n').first : body.toString(),
        name,
      ),
  ];
}

/// Convert only known labels and course names into a draft. Do not persist
/// raw OCR text or use document contents to construct external links.
ScanResult parseCertificate(String raw) {
  final lines = _normalize(raw);
  final explicit = raw
      .split('\n')
      .map((s) => _explicitTitle(s.trim()))
      .whereType<String>()
      .firstOrNull;
  if (explicit != null && explicit.isEmpty) return const ScanResult();
  final title = _markers(lines).firstOrNull?[0];
  return _record(lines, explicit ?? (title == null ? '' : _titleName(title)));
}

ScanResult _record(String lines, String name) {
  final text = lines.replaceAll('\n', '');
  final issuer = _issuer(name);
  var number = _capture(
    lines.replaceAll(RegExp(r'(?:주민|사업자|외국인|법인)등록번호'), ''),
    r'(?:자격증?|인증서?|등록|면허|수료|합격|CERTIFICATE)(?:번호|NO\.?)[:：]?\n?제?([a-z0-9][a-z0-9-]{3,39})',
  );
  if (number.isEmpty && name.isNotEmpty) {
    number = _capture(text, r'제([a-z0-9][a-z0-9-]{3,39})호');
  }
  if (RegExp(r'\d{6}-?\d{7}|^01[016789]-?\d{3,4}-?\d{4}$').hasMatch(number) ||
      !RegExp(r'\d').hasMatch(number)) {
    number = '';
  }
  final grade = _capture(lines, r'(?:^|[^0-9])([1-9]급)');
  final score = _capture(
    text,
    r'(?:총점|점수|TOTALSCORE|TOEIC|TOEFL)[:：]?(\d{1,3})(?!\d)',
  );
  const rangePrefix =
      r'유효기(?:간|한)[:：]?(?:19|20)\d{2}[년./-]\d{1,2}[월./-]\d{1,2}[일.]?(?:부터|[~～-])';
  final expires = _labeledDate(
    text,
    RegExp(rangePrefix).hasMatch(text)
        ? rangePrefix
        : r'만료일(?:자)?|유효기(?:간|한)|VALIDUNTIL|EXPIRATIONDATE|EXPIRES',
  );
  return ScanResult(
    name: name.isEmpty ? _field(lines, _label) : name,
    issuer: issuer.isNotEmpty ? issuer : _field(lines, '발급기관|발행기관|주관기관|시행기관'),
    number: number,
    grade: grade.isNotEmpty
        ? grade
        : score.isNotEmpty
        ? '$score점'
        : _capture(text, r'(?:등급|GRADE)[:：]?(AL|IH|IM[1-3]?|IL|NH|NM|NL)'),
    acquired: _labeledDate(
      text.replaceAll('필기합격일', '필기통과일'),
      r'(?:취득|합격|인증|시험|시행|수료)일(?:자)?|TESTDATE|DATEOFISSUE',
    ),
    expires: expires,
  );
}
