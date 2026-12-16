import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modiin4u/features/admin/widgets/article_extras_fields.dart';

/// Votes are kept by the poll's and its answers' ids (00097), so editing must
/// not change them.
void main() {
  const saved = {
    'id': 'p1',
    'question': 'Q',
    'options': [
      {'id': 'a', 'text': 'A'},
      {'id': 'b', 'text': 'B'},
      {'id': 'c', 'text': 'C'},
    ],
  };

  test('a poll opened and not touched is saved as it was', () {
    expect(ArticlePollController(saved).toJson(), saved);
    expect(ArticlePollController(null).toJson(), isNull);
  });

  test('rewording keeps the ids, and a new answer gets its own', () {
    final p = ArticlePollController(saved);
    p.question.text = 'Better Q';
    p.options[0].text.text = 'Better A';
    p.removeOption(1);
    p.addOption();
    p.options.last.text.text = 'D';
    final json = p.toJson()!;
    final ids = [for (final o in json['options'] as List) (o as Map)['id']];
    expect(json['id'], 'p1');
    expect(ids.take(2), ['a', 'c']);
    expect(ids.toSet().length, 3);
    expect(ids.last, isNot('b'));
  });

  test('a question and two answers, or nothing', () {
    final p = ArticlePollController(null)..start();
    expect(p.problem, isNull);
    expect(p.toJson(), isNull);
    p.question.text = 'Q';
    p.options[0].text.text = 'A';
    expect(p.problem, isNotNull);
    p.options[1].text.text = 'B';
    expect(p.problem, isNull);
    p.question.text = ' ';
    expect(p.problem, isNotNull);
  });

  test('a poll removed and started again is another poll', () {
    final p = ArticlePollController(saved)..clear();
    expect(p.toJson(), isNull);
    p.start();
    p.question.text = 'New';
    p.options[0].text.text = 'A';
    p.options[1].text.text = 'B';
    expect(p.toJson()!['id'], isNot('p1'));
  });

  test('key points are trimmed and blanks dropped', () {
    final k = ArticleKeyPoints(['one', 'two']);
    expect(k.lines.length, 3);
    k.lines[0].text = '  ';
    k.lines[2].text = ' three ';
    expect(k.toList(), ['two', 'three']);
    expect(ArticleKeyPoints(null).toList(), isEmpty);
  });

  testWidgets('the poll fields open, grow to four answers and close', (tester) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final p = ArticlePollController(null);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: ArticlePollFields(controller: p))),
    ));
    expect(find.byType(TextFormField), findsNothing);
    p.start();
    await tester.pump();
    expect(find.byType(TextFormField), findsNWidgets(3));
    p.addOption();
    p.addOption();
    p.addOption();
    await tester.pump();
    expect(find.byType(TextFormField), findsNWidgets(5));
    p.clear();
    await tester.pump();
    expect(find.byType(TextFormField), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
