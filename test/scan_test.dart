import 'package:certy/services/scan_parser.dart';
import 'package:certy/services/scan.dart' show scanCertificates;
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

  test('회원 자격증 목록의 날짜와 등급이 다른 행에 섞이지 않는다', () {
    final records = parseCertificates('''
컴퓨터활용능력 1급 취득일 2025.06.10
워드프로세서 취득일 2024.05.09
정보처리기사 최종합격일 2026.05.19
SQLD 자격번호 SQLD-1234 유효기간 2027.12.01
''');
    expect(records.map((r) => r.name), ['컴퓨터활용능력', '워드프로세서', '정보처리기사', 'SQLD']);
    expect(records.first.grade, '1급');
    expect(records[1].grade, isEmpty);
    expect(records[1].issuer, '대한상공회의소');
    expect(records[1].acquired, DateTime.utc(2024, 5, 9));
    expect(records[2].issuer, '한국산업인력공단');
    expect(records[2].acquired, DateTime.utc(2026, 5, 19));
    expect(records[2].expires, isNull);
    expect(records.last.acquired, isNull);
    expect(records.last.number, 'SQLD-1234');
    expect(records.last.expires, DateTime.utc(2027, 12, 1));
  });

  test('표 붙여넣기 시 필기 날짜와 최종 합격일을 구분한다', () {
    final records = parseCertificates(
      '자격증번호\t자격명\t필기합격일자\t최종합격일자\n'
      '00000000001A\t정보처리산업기사\t2021.02.23\t2021.04.15\n'
      '00000000002A\t전기기사\t2022.04.04\t2022.06.20\n',
    );
    expect(records.map((r) => r.name), ['정보처리산업기사', '전기기사']);
    expect(records.first.number, '00000000001A');
    expect(records.first.acquired, DateTime.utc(2021, 4, 15));
    expect(records.last.number, '00000000002A');
    expect(records.last.acquired, DateTime.utc(2022, 6, 20));
  });

  test('하나의 캡처에 포함된 여러 카드와 반복 어학 시험을 나눈다', () {
    final records = parseCertificates('''
생년월일 2001.01.01
SQL개발자 (SQLD)
자격번호 SQLD-1000
유효기간 2023.10.10 ~ 2025.10.09
한능검 2급
인증번호 75-000010
TOEIC 865점
시험일 2025.04.03
TOEIC 920점
시험일 2026.09.17
''');
    expect(records, hasLength(4));
    expect(records.first.number, 'SQLD-1000');
    expect(records.first.acquired, isNull);
    expect(records.first.expires, DateTime.utc(2025, 10, 9));
    expect(records[1].name, '한국사능력검정시험');
    expect(records[1].grade, '2급');
    expect(records[1].number, '75-000010');
    expect(records[1].expires, isNull);
    expect(records[2].grade, '865점');
    expect(records.last.grade, '920점');
    expect(records.last.acquired, DateTime.utc(2026, 9, 17));
  });

  test('일부만 읽힌 단일 문서의 유효한 항목은 제안한다', () {
    final partial = parseCertificates('자격번호 23-K9-000100\n발급기관 예시협회').single;
    expect(partial.name, isEmpty);
    expect(partial.number, '23-K9-000100');
    expect(partial.issuer, '예시협회');
    final complete = parseCertificates('자격번호 23-K9-000100\n컴활 2급').single;
    expect(complete.number, '23-K9-000100');
    expect(complete.name, '컴퓨터활용능력');
  });

  test('개인 정보가 섞인 명단과 소유자가 다른 자료는 일괄 등록하지 않는다', () {
    expect(parseCertificates('성명\t자격명\t취득일\n가상인\t정보처리기사\t2021.04.12'), isEmpty);
    expect(parseCertificates('성명 예시갑\n컴활 2급\n성명 예시을\nSQLD'), isEmpty);
    expect(parseCertificates('주민등록번호 000000-0000000\n이름 가상인'), isEmpty);
    expect(
      parseCertificates(
        '정보처리기사 생년월일 2002.02.10\n전기산업기사 필기합격일 2026.02.10',
      ).map((r) => r.acquired),
      [null, null],
    );
    expect(parseCertificates(''), isEmpty);
  });

  test('선택을 시작하기 전에 취소하면 파일 선택기를 호출하지 않는다', () async {
    expect(await scanCertificates(cancelled: () => true), isNull);
  });

  test('번호가 제목 앞에 오는 카드에서 다음 자격증 번호가 섞이지 않는다', () {
    const first = '자격번호 24-K9-000100\n취득일 2024.07.18\n컴활 1급';
    const second = '자격번호 25-K9-000222\n취득일 2025.08.19\n워드프로세서';
    final cards = parseCertificates('$first\n\n$second');
    expect(cards.map((r) => r.number), ['24-K9-000100', '25-K9-000222']);
    expect(cards.first.acquired, DateTime.utc(2024, 7, 18));
    final ambiguous = parseCertificates('$first\n$second');
    expect(ambiguous.first.number, isEmpty);
    expect(ambiguous.first.acquired, isNull);
    expect(ambiguous.first.grade, '1급');
  });

  test('제목과 같은 행에 있는 다른 소유자의 정보도 제외한다', () {
    expect(parseCertificates('성명 예시갑 | 자격명 컴활\n성명 예시을 | 자격명 워드프로세서'), isEmpty);
    expect(
      parseCertificates('생년월일 2001.03.20\n컴활\n생년월일 2001.05.20\nSQLD'),
      isEmpty,
    );
  });

  test('새 자격명은 공백을 유지하고 같은 줄의 입력 항목과 구분한다', () {
    const rows = '자격명: 예시 시험 취득일: 2025.02.02\n자격명: 새자격 자격번호 EX-0001';
    final records = parseCertificates(rows);
    expect(records.map((r) => r.name), ['예시 시험', '새자격']);
    expect(records.first.acquired, DateTime.utc(2025, 2, 2));
    expect(records.first.number, isEmpty);
    expect(records.last.number, 'EX-0001');
    expect(records.last.acquired, isNull);
    expect(parseCertificate(rows.split('\n').first).name, '예시 시험');
  });

  test('자격명 열에서 미등록 종목과 기존 종목의 번호를 분리한다', () {
    final records = parseCertificates(
      '자격명\t자격번호\t취득일\n'
      '워드프로세서\tWP-1001\t2025.03.01\n'
      '시각디자인\tEX-0001\t2025.04.01\n'
      '예시 시험\tSQLD-1234\t2025.05.01\n'
      '정보처리기사\tQR-2100\t2025.06.01',
    );
    expect(records.map((r) => r.name), ['워드프로세서', '시각디자인', '예시 시험', '정보처리기사']);
    expect(records.map((r) => r.number), [
      'WP-1001',
      'EX-0001',
      'SQLD-1234',
      'QR-2100',
    ]);
    expect(records.map((r) => r.acquired?.month), [3, 4, 5, 6]);
    expect(records[2].issuer, isEmpty);
    expect(parseCertificates('자격명 취득일\n예시 시험 2025.02.02').single.name, '예시 시험');
  });

  test('알 수 없는 행의 취득일이나 번호를 앞 자격증에 붙이지 않는다', () {
    final records = parseCertificates(
      '컴활 1급\n시각디자인 취득일: 2025.08.20\n자격번호 EX-5000\nSQLD\nXYZ-24\n취득일 2025.11.12',
    );
    expect(records.map((r) => r.name), ['컴퓨터활용능력', 'SQLD']);
    expect(
      records.every((r) => r.acquired == null && r.number.isEmpty),
      isTrue,
    );
    expect(parseCertificates('자격명: 성명 김예시 주민등록번호 000000-0000000'), isEmpty);
  });

  test('목록 한도 초과는 51개를 반환하여 호출부가 감지한다', () {
    for (final separator in ['\n', '\n\n', ' | ']) {
      final rows = List.filled(120, '컴활 1급').join(separator);
      expect(parseCertificates(rows), hasLength(51));
    }
  });
}
