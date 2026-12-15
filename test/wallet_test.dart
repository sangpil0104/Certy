import 'dart:convert';

import 'package:certy/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final jan1 = DateTime.utc(2028);
  final mar31 = DateTime.utc(2028, 3, 31);

  Credential record(
    String id, {
    String? group,
    String grade = '',
    DateTime? acquired,
    DateTime? expires,
  }) => Credential(
    id: id,
    group: group ?? id,
    name: 'TOEIC',
    kind: Kind.language,
    grade: grade,
    acquired: acquired,
    expires: expires,
  );

  Exam exam(
    String id,
    DateTime date, {
    DateTime? open,
    DateTime? close,
    Stage stage = Stage.studying,
  }) => Exam(
    id: id,
    name: '컴퓨터활용능력',
    date: date,
    open: open,
    close: close,
    stage: stage,
  );

  group('Calendar dates', () {
    test(
      'uses calendar days across year boundaries, leap day and clock times',
      () {
        expect(after(jan1, -1), DateTime.utc(2027, 12, 31));
        expect(
          after(DateTime(2028, 2, 28, 23, 59), 1),
          DateTime.utc(2028, 2, 29),
        );
        expect(until(DateTime.utc(2028, 3, 1), DateTime(2028, 2, 28, 23)), 2);
        expect(until(jan1, DateTime(2028, 1, 1, 18)), 0);
        expect(stamp(jan1), '2028.01.01');
        expect([dday(3), dday(0), dday(-2)], ['D-3', 'D-Day', 'D+2']);
      },
    );

    test(
      'expires at the end of the last valid day, including the 90-day boundary',
      () {
        final current = record('a', expires: mar31);
        expect(current.validity(DateTime.utc(2027, 12, 31)), '2028.03.31까지');
        expect(current.validity(jan1), 'D-90');
        expect(current.validity(DateTime(2028, 3, 31, 23, 59)), 'D-Day');
        expect(current.expired(mar31), isFalse);
        expect(current.validity(DateTime.utc(2028, 4, 1)), '기간 만료');
        expect(record('forever').validity(jan1), '만료 없음');
      },
    );

    test('due list shows only current representatives in order of expiry', () {
      final wallet = Wallet(
        records: [
          record('later', expires: mar31),
          record('forever'),
          record('far', expires: after(mar31, 1)),
          record('past', expires: after(jan1, -1)),
          record('today', expires: jan1),
          record('hidden', group: 'later', expires: after(jan1, 1)),
        ],
      );
      expect(wallet.due(jan1).map((c) => c.id), ['today', 'later']);
    });
  });

  group('Attempts and representatives', () {
    test(
      'adding and editing attempts keeps a chosen representative and preserves history',
      () {
        final first = record('a', group: 'lang', acquired: jan1);
        final second = record('b', group: 'lang', acquired: mar31);
        final original = const Wallet()
            .save(first)
            .save(second)
            .save(record('other'));
        expect(original.items.map((c) => c.id), ['other', 'a']);
        expect(original.history('lang').map((c) => c.id), ['b', 'a']);

        final promoted = original.save(second, primary: true);
        final updated = promoted
            .save(record('a', group: 'lang', grade: '780점', acquired: jan1))
            .save(record('b', group: 'lang', grade: '830점', acquired: mar31));
        expect(updated.items.map((c) => c.id), ['b', 'other']);
        expect(updated.history('lang').map((c) => c.grade), ['830점', '780점']);
        expect(original.history('lang').map((c) => c.grade), ['', '']);
        expect(
          updated.remove('b').items.map((c) => c.id),
          containsAll(['other', 'a']),
        );
        expect(updated.remove('a').remove('b').items.single.id, 'other');
      },
    );

    test('only the selected attempt contributes expiry reminders', () {
      final older = record('old', group: 'lang', expires: mar31);
      final newer = record(
        'new',
        group: 'lang',
        expires: DateTime.utc(2029, 5, 1),
      );
      final wallet = const Wallet().save(older).save(newer);
      expect(wallet.events.map((e) => e.date), [
        jan1,
        DateTime.utc(2028, 3, 1),
        DateTime.utc(2028, 3, 24),
      ]);
      final promoted = wallet.save(newer, primary: true);
      expect(promoted.events, hasLength(3));
      expect(promoted.events.first.date, DateTime.utc(2029, 1, 31));
      expect(promoted.due(jan1), isEmpty);
    });
  });

  group('Exam schedule and alerts', () {
    test('includes both days of registration, excluding completed exams', () {
      final closing = DateTime.utc(2028, 1, 4);
      final upcoming = exam('a', mar31, open: jan1, close: closing);
      expect(upcoming.registration(after(jan1, -1)), '2028.01.01 접수 시작');
      expect(upcoming.registration(jan1), '접수 중 · 2028.01.04 마감');
      expect(upcoming.registration(closing), '접수 중 · 2028.01.04 마감');
      expect(upcoming.registration(after(closing, 1)), isNull);
      for (final stage in [Stage.taken, Stage.passed]) {
        final done = exam('b', mar31, open: jan1, close: closing, stage: stage);
        expect(done.registration(jan1), isNull);
        expect(done.upcoming(jan1), isFalse);
        expect(Wallet(exams: [done]).events, isEmpty);
      }
    });

    test('upcoming exams include today and update by id', () {
      final wallet = const Wallet()
          .saveExam(exam('today', jan1))
          .saveExam(exam('other', mar31))
          .saveExam(exam('past', after(jan1, -1)));
      expect(wallet.upcoming(jan1).map((e) => e.id), ['today', 'other']);
      final done = wallet.saveExam(exam('today', jan1, stage: Stage.taken));
      expect(done.exams, hasLength(3));
      expect(done.upcoming(jan1).single.id, 'other');
      expect(done.removeExam('other').upcoming(jan1), isEmpty);
    });

    test(
      'merges 90/30/7-day alerts and registration dates chronologically',
      () {
        final open = DateTime.utc(2028, 2, 27);
        final close = DateTime.utc(2028, 3, 3);
        final wallet = Wallet(
          records: [
            record('lang', expires: mar31),
            record('never'),
          ],
          exams: [
            exam('a', mar31, open: open, close: close),
            exam('b', mar31),
          ],
        );
        expect(wallet.events.map((event) => event.date), [
          jan1,
          open,
          DateTime.utc(2028, 3, 1),
          close,
          DateTime.utc(2028, 3, 24),
        ]);
        expect(wallet.events.map((event) => event.title), [
          '자격증 만료 90일 전',
          '오늘 접수 시작',
          '자격증 만료 30일 전',
          '오늘 접수 마감',
          '자격증 만료 7일 전',
        ]);
      },
    );

    test('one-day registration windows emit a single reminder', () {
      final wallet = Wallet(
        exams: [exam('a', mar31, open: jan1, close: jan1)],
      );
      expect(wallet.events.single.date, jan1);
    });

    test('a standalone deadline is visible and produces a closing alert', () {
      final deadline = exam('a', mar31, close: jan1);
      expect(deadline.registration(after(jan1, -1)), '2028.01.01 접수 마감');
      expect(deadline.registration(jan1), '2028.01.01 접수 마감');
      expect(deadline.registration(after(jan1, 1)), isNull);
      final alert = Wallet(exams: [deadline]).events.single;
      expect(alert.title, '오늘 접수 마감');
      expect(alert.date, jan1);
    });
  });

  group('Saved data', () {
    test(
      'JSON round trip preserves every field, category and representative order',
      () {
        final wallet = Wallet.sample(
          jan1,
        ).saveExam(exam('passed', jan1, stage: Stage.passed));
        final complete = Wallet(
          records: [
            ...wallet.records,
            for (final kind in Kind.values)
              Credential(
                id: kind.name,
                group: kind.name,
                name: kind.label,
                kind: kind,
                issuer: '발급기관',
                grade: '1급',
                number: '000123-A',
                link: 'https://example.com/report',
                memo: '한글\nCerty 🌱',
              ),
          ],
          exams: wallet.exams,
        );
        final restored = Wallet.fromJson(
          jsonDecode(jsonEncode(complete.toJson())),
        );
        expect(restored.toJson(), complete.toJson());
        expect(
          restored.items.map((c) => c.id),
          complete.items.map((c) => c.id),
        );
        expect(
          restored.events.map((e) => e.date),
          complete.events.map((e) => e.date),
        );
        expect(Wallet.fromJson(const Wallet().toJson()).records, isEmpty);
      },
    );

    test('unknown wallet schema versions are rejected', () {
      expect(() => Wallet.fromJson({'version': 99}), throwsFormatException);
    });
  });

  group('Issuer links', () {
    test(
      'recognizes common aliases and directs users to the appropriate issuer',
      () {
        for (final (alias, host) in [
          ('한능검 심화', 'www.historyexam.go.kr'),
          ('한국사 능력 검정 시험', 'www.historyexam.go.kr'),
          ('sqld', 'www.dataq.or.kr'),
          ('SQL 개발자', 'www.dataq.or.kr'),
          ('컴활 1급', 'license.korcham.net'),
          ('컴퓨터 활용 능력', 'license.korcham.net'),
        ]) {
          final url = matchItem(alias)!.url;
          expect(validLink(url), isTrue);
          expect(Uri.parse(url).host, host);
        }
        expect(matchItem('직접 등록한 수료증'), isNull);
      },
    );

    test(
      'rejects insecure schemes, credentials, whitespace and missing hostnames',
      () {
        expect(validLink('https://example.org/cert?lang=ko#download'), isTrue);
        for (final invalid in [
          '',
          'example.org',
          'http://example.org/',
          'file:///test.pdf',
          'javascript:alert(1)',
          'https://user:pass@example.org/',
          'https://example.org/path with spaces',
          'https:///cert.pdf',
          'https://localhost/',
          'https://.',
          'https://example..org/',
          'https://-example.org/',
          'https://example-.org/',
        ]) {
          expect(validLink(invalid), isFalse, reason: invalid);
        }
      },
    );
  });
}
