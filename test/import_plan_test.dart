import 'package:certy/import_plan.dart';
import 'package:certy/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final first = DateTime.utc(2026, 1, 15);
  final second = DateTime.utc(2026, 9, 20);
  Credential entry(
    String id, {
    String? group,
    String name = 'TOEIC',
    Kind kind = Kind.language,
    String issuer = '한국TOEIC위원회',
    String grade = '870점',
    String number = '',
    DateTime? date,
    DateTime? expires,
    bool noExpiry = false,
  }) => Credential(
    id: id,
    group: group ?? id,
    name: name,
    kind: kind,
    number: number,
    issuer: issuer,
    grade: grade,
    acquired: date,
    expires: expires,
    noExpiry: noExpiry,
    memo: '메모 $id',
    link: 'https://example.org/$id',
  );

  test('normalize aliases, embedded grades and OCR typography', () {
    for (final (kind, name, alias, issuer) in [
      (Kind.history, '한국사 능력 검정 시험', '한능검 심화 1급', '국사편찬위원회'),
      (Kind.tech, '컴퓨터 활용 능력', '컴활 (1급)', '대한상공회의소'),
      (Kind.private, 'SQL 개발자', 'ＳＱＬＤ', '한국데이터산업진흥원'),
    ]) {
      final saved = entry(
        'old',
        kind: kind,
        name: name,
        issuer: issuer,
        number: '제 Ab-00123 호',
        grade: kind == Kind.private ? '' : '1급',
      );
      final scan = entry(
        'scan',
        kind: kind,
        name: alias,
        issuer: issuer,
        number: 'ＡＢ–００１２３',
        grade: '',
      );
      final plan = ImportPlan(Wallet(records: [saved]), [scan]);
      expect(plan.duplicate(0), isTrue, reason: alias);
      expect(plan.similar(0), isFalse);
      expect(plan.apply({0}).records, [saved]);
    }
  });

  test(
    'a shared title alone never suppresses distinct or incomplete records',
    () {
      final old = entry('old', number: 'AB-12', date: first);
      final incoming = [
        entry('number', number: 'AB-13', date: first),
        entry('date', number: 'AB-12', date: second),
        entry('issuer', number: 'AB-12', date: first, issuer: '기관 B'),
        entry('grade', number: 'AB-12', date: first, grade: '910점'),
        entry('expires', number: 'AB-12', date: first, expires: second),
        entry('permanent', number: 'AB-12', date: first, noExpiry: true),
        entry('undated', number: 'AB-12'),
        entry('missing number', date: first),
        entry('unknown issuer', date: first, number: 'AB-12', issuer: ''),
        entry(
          'other category',
          date: first,
          number: 'AB-12',
          kind: Kind.course,
        ),
      ];
      final plan = ImportPlan(Wallet(records: [old]), incoming);
      final all = incoming.indexed.map((pair) => pair.$1).toSet();
      expect(all.any(plan.duplicate), isFalse);
      expect(all.every(plan.similar), isTrue);
      final wallet = plan.apply(all);
      expect(wallet.records, hasLength(incoming.length + 1));
      expect(wallet.items.map((c) => c.id), [
        'old',
        'issuer',
        'unknown issuer',
        'other category',
      ]);
      expect(wallet.records.first, same(old));
    },
  );

  test(
    'check the entire history and preserve the chosen primary and exams',
    () {
      final primary = entry('chosen', date: first, group: 'lang');
      final other = entry('recent', date: second, group: 'lang');
      final exam = Exam(id: 'exam', name: 'SQLD', date: second);
      final current = Wallet(records: [primary, other], exams: [exam]);
      final next = entry('next', grade: '990점', date: after(second, 1));
      final plan = ImportPlan(current, [
        entry(
          'duplicate',
          name: '토익',
          issuer: '한국토익위원회',
          grade: '870',
          date: DateTime(2026, 9, 20, 19),
        ),
        next,
      ]);
      expect(plan.duplicate(0), isTrue);
      expect(plan.similar(1), isTrue);
      final applied = plan.apply({0, 1});
      expect(applied.items.single, same(primary));
      expect(applied.history('lang').map((e) => e.id), [
        'next',
        'recent',
        'chosen',
      ]);
      expect(applied.records.last.toJson(), {
        ...next.toJson(),
        'group': 'lang',
      });
      expect(applied.exams, [exam]);
      expect(current.records, [primary, other]);
      expect(plan.apply({0}), same(current));
    },
  );

  test('the first of two identical scans controls selection', () {
    final plan = ImportPlan(const Wallet(), [
      entry('a', date: first),
      entry('b', date: first),
    ]);
    expect(plan.duplicate(0), isFalse);
    expect(plan.similar(0), isFalse);
    expect(plan.duplicate(1), isTrue);
    expect(plan.apply({1}).records, isEmpty);
    expect(plan.apply({0, 1}).records.single.id, 'a');
  });

  test('equal scores without dates or numbers need manual review', () {
    final plan = ImportPlan(const Wallet(), [entry('a'), entry('b')]);
    for (final i in [0, 1]) {
      expect(plan.duplicate(i), isFalse);
      expect(plan.similar(i), isTrue);
    }
    expect(plan.apply({1}).records.single.id, 'b');
    expect(plan.apply({1, 0}).items.single.id, 'a');
  });

  test('only selected dates decide a new language primary', () {
    final plan = ImportPlan(const Wallet(), [
      entry('unknown'),
      entry('old', date: first),
      entry('latest', date: second, name: '토익'),
      entry('speaking', name: 'TOEIC Speaking', date: second),
    ]);
    expect(plan.similar(0), isTrue);
    expect(plan.similar(1), isTrue);
    expect(plan.similar(2), isTrue);
    expect(plan.similar(3), isFalse);
    final wallet = plan.apply({3, 2, 0, 1});
    expect(wallet.items.map((c) => c.id), ['latest', 'speaking']);
    expect(wallet.history('latest').map((c) => c.id), [
      'latest',
      'old',
      'unknown',
    ]);
    expect(plan.apply({0, 1}).items.single.id, 'old');
  });

  test(
    'distinct qualifications keep separate cards and reused IDs stay safe',
    () {
      final old = entry('taken', group: 'previous');
      final plan = ImportPlan(Wallet(records: [old]), [
        entry('taken', name: '컴활 1급', kind: Kind.tech, grade: '', date: first),
        entry(
          'previous',
          name: '컴활 2급',
          kind: Kind.tech,
          grade: '',
          date: first,
        ),
        entry('course', name: '컴퓨터활용능력 기초반', kind: Kind.course, date: first),
      ]);
      expect(plan.similar(0), isTrue);
      expect(plan.similar(1), isTrue);
      expect(plan.similar(2), isFalse);
      final wallet = plan.apply({0, 1, 2});
      expect(wallet.items, hasLength(4));
      expect(wallet.records.map((c) => c.id).toSet(), hasLength(4));
      expect(wallet.records.first, same(old));
    },
  );
}
