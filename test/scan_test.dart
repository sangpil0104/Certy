import 'package:certy/services/scan_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('한능검 띄어쓰기, 인증번호, 등급을 읽고 생일은 무시한다', () {
    final draft = parseCertificate('''
한국사 능력 검정 시험
생년월일 2002.01.20
인증 번호 : 제 82-000123호
등 급 1 급
시행일자 2025년 5월 3일
''');
    expect(draft.name, '한국사능력검정시험');
    expect(draft.issuer, '국사편찬위원회');
    expect(draft.number, '82-000123');
    expect(draft.grade, '1급');
    expect(draft.acquired, DateTime.utc(2025, 5, 3));
    expect(draft.expires, isNull);
  });

  test('SQL 개발자 유효기간의 마지막 날짜를 인식한다', () {
    final draft = parseCertificate('''
SQL 개발자
자격 번호：SQLD-000123
취득일 2024/02/29
유효 기간 2024. 02. 29. ~ 2026. 02. 28.
''');
    expect(draft.name, 'SQLD');
    expect(draft.issuer, '한국데이터산업진흥원');
    expect(draft.number, 'SQLD-000123');
    expect(draft.acquired, DateTime.utc(2024, 2, 29));
    expect(draft.expires, DateTime.utc(2026, 2, 28));
  });

  test('컴활 서식의 번호와 자격명을 구분한다', () {
    final draft = parseCertificate('''
자격증 번호
24-K9-001234
컴퓨터활용능력 2급
합격일자 2026-04-12
''');
    expect(draft.name, '컴퓨터활용능력');
    expect(draft.grade, '2급');
    expect(draft.number, '24-K9-001234');
    expect(draft.issuer, '대한상공회의소');
    expect(draft.acquired, DateTime.utc(2026, 4, 12));
  });

  test('어학 성적표의 시험일과 만료일을 읽는다', () {
    final draft = parseCertificate('''
TOEIC
Total Score 865
Test Date 2025.11.05
Valid Until 2027.11.04
''');
    expect(draft.name, 'TOEIC');
    expect(draft.grade, '865점');
    expect(draft.acquired, DateTime.utc(2025, 11, 5));
    expect(draft.expires, DateTime.utc(2027, 11, 4));
  });

  test('수료증은 명시된 과정명과 발행기관만 제안한다', () {
    final draft = parseCertificate('과정명: 재무관리\n발행기관: 예시대학교\n2025.01.02');
    expect(draft.name, '재무관리');
    expect(draft.issuer, '예시대학교');
    expect(draft.acquired, isNull);
  });

  test('개인 식별번호, 비정상 날짜, 미완성 유효기간은 제외한다', () {
    final draft = parseCertificate('''
등록번호 000000-0000000
취득일 2025년 2월 29일
유효기간 2025.04.10 ~ 
생년월일 2006.05.09
''');
    expect(draft.isEmpty, isTrue);
    expect(parseCertificate('  \n').isEmpty, isTrue);
  });
}
