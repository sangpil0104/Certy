import 'wallet.dart';

typedef _Test = ({String name, String issuer});
typedef _Key = ({
  _Test test,
  Kind kind,
  String number,
  String grade,
  DateTime? acquired,
  DateTime? expires,
  bool noExpiry,
});

/// A title alone is not enough to exclude a scan. In particular, repeat
/// language scores can be identical even when the test dates are unknown.
bool _identifiable(_Key key) =>
    key.test.name.isNotEmpty &&
    (key.number.isNotEmpty ||
        (key.acquired != null &&
            (key.grade.isNotEmpty || key.test.issuer.isNotEmpty)));

/// Classify once so toggling a checkbox never enables a second copy of a
/// blocked row. Recreate the plan if a user edits a candidate.
class ImportPlan {
  ImportPlan(Wallet current, List<Credential> incoming)
    : _current = current,
      incoming = List.unmodifiable(incoming),
      _keys = incoming.map(_key).toList() {
    final seen = <_Key>{};
    final names = <String, int>{};
    void remember(String name) => names[name] = (names[name] ?? 0) + 1;

    for (final record in current.records) {
      final key = _key(record);
      seen.add(key);
      remember(key.test.name);
      if (key.kind == Kind.language) {
        _groups.putIfAbsent(key.test, () => record.group);
      }
    }
    for (final (i, key) in _keys.indexed) {
      if (_identifiable(key) && !seen.add(key)) {
        _duplicates.add(i);
      } else {
        remember(key.test.name);
      }
    }
    for (final (i, key) in _keys.indexed) {
      final name = key.test.name;
      if (!duplicate(i) && name.isNotEmpty && names[name]! > 1) {
        _similar.add(i);
      }
    }
  }

  final Wallet _current;
  final List<Credential> incoming;
  final List<_Key> _keys;
  final _groups = <_Test, String>{};
  final _duplicates = <int>{};
  final _similar = <int>{};

  bool duplicate(int index) => _duplicates.contains(index);
  bool similar(int index) => _similar.contains(index);

  Wallet apply(Set<int> selected) {
    final additions = <int, Credential>{};
    final latest = <_Test, int>{};
    // A group ID can outlive the record that originally supplied its ID.
    final used = {
      for (final r in _current.records) ...[r.id, r.group],
    };
    for (final (i, row) in incoming.indexed) {
      if (!selected.contains(i) || duplicate(i)) continue;
      var id = row.id;
      var suffix = 0;
      while (id.isEmpty || !used.add(id)) {
        id = '${row.id}-import-${++suffix}';
      }
      additions[i] = _copy(row, id, id);
      final key = _keys[i];
      if (key.kind != Kind.language || key.test.name.isEmpty) continue;
      final previous = latest[key.test];
      final date = key.acquired;
      if (previous == null ||
          (date != null &&
              (_keys[previous].acquired == null ||
                  date.isAfter(_keys[previous].acquired!)))) {
        latest[key.test] = i;
      }
    }
    if (additions.isEmpty) return _current;

    // Wallet.items exposes the first row in each group. Keep current rows
    // untouched, then place new representatives before their other attempts.
    final records = [..._current.records];
    final attempts = <Credential>[];
    for (final entry in additions.entries) {
      final row = entry.value;
      final test = _keys[entry.key].test;
      final best = latest[test];
      if (row.kind != Kind.language || best == null) {
        records.add(row);
        continue;
      }
      final group = _groups[test] ?? additions[best]!.id;
      if (group == row.id) {
        records.add(row);
      } else {
        attempts.add(_copy(row, row.id, group));
      }
    }
    return Wallet(records: records..addAll(attempts), exams: _current.exams);
  }
}

Credential _copy(Credential row, String id, String group) {
  if (row.id == id && row.group == group) return row;
  return Credential(
    id: id,
    group: group,
    name: row.name,
    kind: row.kind,
    issuer: row.issuer,
    number: row.number,
    grade: row.grade,
    acquired: row.acquired,
    expires: row.expires,
    noExpiry: row.noExpiry,
    link: row.link,
    memo: row.memo,
  );
}

String _compact(String text) => text
    .replaceAllMapped(
      RegExp('[！-～]'),
      (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0xfee0),
    )
    .replaceAll(RegExp(r'[\s\u00a0\u200b\u3000]'), '')
    .toLowerCase();

_Key _key(Credential row) {
  var name = _compact(row.name);
  var grade = _compact(row.grade);
  // Only collapse complete aliases. A course about SQLD is not SQLD.
  final exam = RegExp(
    r'^(한능검|한국사능력검정(?:시험)?|컴활|컴퓨터활용능력)(심화|기본)?(?:\(?(\d급)\)?)?$',
  ).firstMatch(name);
  if (exam != null) {
    name = exam[1]!.startsWith('컴') ? '컴퓨터활용능력' : '한국사능력검정시험';
    final embedded = exam[3];
    if (grade.isEmpty) {
      grade = embedded ?? exam[2] ?? '';
    } else if (embedded != null && embedded != grade) {
      // An OCR conflict between two explicit grades requires review.
      grade = '$embedded/$grade';
    }
  }
  name = switch (name) {
    'sql개발자' || 'sql개발자(sqld)' || 'sqld(sql개발자)' => 'sqld',
    '토익' => 'toeic',
    '토익스피킹' => 'toeicspeaking',
    '오픽' => 'opic',
    '토플' => 'toefl',
    _ => name,
  };
  final issuer = switch (_compact(row.issuer)) {
    '대한상의' => '대한상공회의소',
    '한국토익위원회' => '한국toeic위원회',
    'kdata' => '한국데이터산업진흥원',
    final value => value,
  };
  if (row.kind == Kind.language && RegExp(r'^\d+점$').hasMatch(grade)) {
    grade = grade.substring(0, grade.length - 1);
  }
  final number = _compact(row.number)
      .replaceAll(RegExp('[-‐‑–—−]'), '')
      .replaceFirstMapped(RegExp(r'^제(.+)호$'), (m) => m[1]!);
  return (
    test: (name: name, issuer: issuer),
    kind: row.kind,
    grade: grade,
    number: number,
    acquired: row.acquired == null ? null : day(row.acquired!),
    expires: row.expires == null ? null : day(row.expires!),
    noExpiry: row.expires == null && row.noExpiry,
  );
}
