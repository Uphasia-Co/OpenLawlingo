import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_lawlingo_mobile/game/paragraphs.dart';

void main() {
  // Live section texts from law.uphasia.com (29 Nov 2026), one line each.
  final texts = (jsonDecode(File('test/fixtures/statute_texts.json').readAsStringSync()) as Map).cast<String, String>();

  test('ม.15 has two paragraphs, the second on its own line after a blank line', () {
    final out = layoutStatute('15', texts['15']!);
    expect(out.split('\n\n').length, 2);
    expect(out.split('\n\n')[1], startsWith('ทารกในครรภ์มารดา'));
  });

  test('ม.9 has three paragraphs; ม.175 lists its items on separate lines', () {
    expect(layoutStatute('9', texts['9']!).split('\n\n').length, 3);
    final items = layoutStatute('175', texts['175']!).split('\n').where((l) => l.startsWith('(')).length;
    expect(items, 4); // (๑)–(๔), then a closing paragraph
  });

  test('every break phrase is found in its live section text, in order', () {
    for (final e in kParagraphBreaks.entries) {
      final out = layoutStatute(e.key, texts[e.key]!);
      final breaks = '\n'.allMatches(out).length;
      final expected = e.value.fold<int>(0, (n, b) => n + (b.startsWith('\n\n') ? 2 : 1));
      expect(breaks, expected, reason: 'ม.${e.key}');
    }
  });

  test('layout only adds line breaks: the words are unchanged', () {
    for (final e in texts.entries) {
      final out = layoutStatute(e.key, e.value);
      expect(out.replaceAll(RegExp(r'\s+'), ''), e.value.replaceAll(RegExp(r'\s+'), ''), reason: 'ม.${e.key}');
    }
  });

  test('single-paragraph sections are left as they are', () {
    expect(layoutStatute('21', texts['21']!), texts['21']);
  });
}
