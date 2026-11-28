// Checks every real question: run with
//   QUESTIONS_JSON=<file> flutter test test/question_database_check_test.dart
// where the file is a list of {"n": number, "o": [options], "c": [correct]}.
// Skipped when no file is given.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:amategeko_app/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final String? path = Platform.environment['QUESTIONS_JSON'];
  test('every published question survives shuffling', () {
    final List<dynamic> rows = jsonDecode(File(path!).readAsStringSync()) as List<dynamic>;
    final RegExp group = RegExp(r'^\s*([A-Da-d](?:\s*(?:,|na|&)\s*[A-Da-d])+)(?![A-Za-z])', caseSensitive: false);
    final List<String> problems = <String>[];
    // Letters named by a combined option, as the options they point at.
    Set<String> named(String option, List<String> all) => <String>{
          for (final Match m in RegExp(r'\b[A-Da-d]\b').allMatches(group.firstMatch(option)!.group(1)!))
            all[m.group(0)!.toUpperCase().codeUnitAt(0) - 65]
        };
    for (final dynamic row in rows) {
      final List<String> options = (row['o'] as List<dynamic>).cast<String>();
      final int correct = (row['c'] as List<dynamic>).first as int;
      final Question q = Question(id: '${row['n']}', categoryId: 'c', text: '', options: options, correctIndex: correct, explanation: '');
      for (int seed = 0; seed < 100; seed++) {
        final Question s = q.shuffled(Random(seed));
        if (!group.hasMatch(options[correct]) && s.correctAnswer != options[correct]) {
          problems.add('#${row['n']}: wrong correct answer');
        }
        for (int i = 0; i < s.options.length; i++) {
          if (!group.hasMatch(s.options[i])) continue;
          final String original = options.firstWhere((String o) => group.hasMatch(o) && named(o, options).length == named(s.options[i], s.options).length && named(o, options).containsAll(named(s.options[i], s.options)), orElse: () => '');
          if (original.isEmpty) problems.add('#${row['n']}: letters point at the wrong options: ${s.options}');
          if (i < 2) problems.add('#${row['n']}: combined option near the top: ${s.options}');
        }
      }
    }
    expect(problems.toSet().take(15).toList(), isEmpty, reason: '${rows.length} questions');
  }, skip: path == null ? 'set QUESTIONS_JSON to check the database' : false);
}
