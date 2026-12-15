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
  if (value.contains(RegExp(r'성명|생년월일|주민|주소|전화|번호|연락처|이메일|@|\d{6}'))) {
    return '';
  }
  return value;
}

/// Convert only known labels and course names into a draft. Do not persist
/// raw OCR text or use document contents to construct external links.
ScanResult parseCertificate(String raw) {
  final lines = raw
      .replaceAll(RegExp(r'\r\n?'), '\n')
      .replaceAll(RegExp(r'[ \t\u00a0\u200b\u3000]'), '')
      .replaceAll(RegExp(r'\n+'), '\n')
      .replaceAll(RegExp('[‐‑–—−]'), '-');
  final text = lines.replaceAll('\n', '');
  final known = matchItem(text);
  final name =
      known?.name ?? _capture(text, r'(OPIc|TOEIC|TOEFL|ADsP|정보처리기사|운전면허증)');
  var number = _capture(
    lines,
    r'(?:자격증?|인증서?|등록|면허|수료|합격|CERTIFICATE)(?:번호|NO\.?)[:：]?\n?제?([a-z0-9][a-z0-9-]{3,39})',
  );
  if (number.isEmpty && known != null) {
    number = _capture(text, r'제([a-z0-9][a-z0-9-]{3,39})호');
  }
  if (RegExp(r'\d{6}-?\d{7}').hasMatch(number) ||
      !RegExp(r'\d').hasMatch(number)) {
    number = '';
  }
  final grade = _capture(lines, r'(?:^|[^0-9])([1-9]급)');
  final score = _capture(text, r'(?:총점|점수|TOTALSCORE)[:：]?(\d{1,3})(?!\d)');
  const rangePrefix =
      r'유효기(?:간|한)[:：]?(?:19|20)\d{2}[년./-]\d{1,2}[월./-]\d{1,2}[일.]?(?:부터|[~～-])';
  final expires = _labeledDate(
    text,
    RegExp(rangePrefix).hasMatch(text)
        ? rangePrefix
        : r'만료일(?:자)?|유효기(?:간|한)|VALIDUNTIL|EXPIRATIONDATE|EXPIRES',
  );
  return ScanResult(
    name: name.isEmpty ? _field(lines, '자격증?명|(?:자격)?종목명?|시험명|과정명') : name,
    issuer: known?.issuer ?? _field(lines, '발급기관|발행기관|주관기관|시행기관'),
    number: number,
    grade: grade.isNotEmpty
        ? grade
        : score.isNotEmpty
        ? '$score점'
        : _capture(text, r'(?:등급|GRADE)[:：]?(AL|IH|IM[1-3]?|IL|NH|NM|NL)'),
    acquired: _labeledDate(
      text,
      r'(?:취득|합격|인증|시험|시행|수료)일(?:자)?|TESTDATE|DATEOFISSUE',
    ),
    expires: expires,
  );
}
