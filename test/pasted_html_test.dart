import 'package:flutter_test/flutter_test.dart';
import 'package:modiin4u/features/admin/widgets/editor_html.dart';
import 'package:modiin4u/features/admin/widgets/pasted_html.dart';
import 'package:vsc_quill_delta_to_html/vsc_quill_delta_to_html.dart';

/// What the article editor would save after this paste: the HTML read into
/// the editor and written out again, as admin_rich_editor.dart does.
String saved(String html) {
  final ops = editorDelta(html).toJson().cast<Map<String, dynamic>>();
  return QuillDeltaToHtmlConverter(
    ops,
    ConverterOptions(
      multiLineParagraph: false,
      converterOptions: OpConverterOptions(inlineStylesFlag: false),
    ),
  ).convert();
}

void main() {
  // What Google Docs puts on the clipboard (23 Oct): everything inside a
  // "not bold" <b>, formatting as styled spans.
  const docs =
      '<meta charset="utf-8"><b style="font-weight:normal;" id="docs-internal-guid-ab12">'
      '<h2 dir="rtl"><span style="font-size:16pt;font-weight:400;">פרשת לך לך</span></h2>'
      '<p dir="rtl"><span style="font-weight:400;">פותחת ב</span>'
      '<span style="font-weight:700;">ניסיון קשה</span>'
      '<span style="font-weight:400;"> ו</span>'
      '<span style="font-style:italic;font-weight:400;">נטוי</span></p>'
      '<ul><li dir="rtl"><p dir="rtl"><span style="font-weight:400;">פריט</span></p></li></ul>'
      '<p dir="rtl"><a href="https://www.modiin4u.co.il/">'
      '<span style="text-decoration:underline;font-weight:400;">קישור</span></a></p></b>';

  test('a Google Docs paste keeps its headings, bold, italic, lists and links', () {
    final html = saved(cleanPastedHtml(docs));
    expect(html, contains('<h2>פרשת לך לך</h2>'));
    expect(html, contains('<strong>ניסיון קשה</strong>'));
    expect(html, contains('<em>נטוי</em>'));
    expect(html, contains('<ul><li>פריט</li></ul>'));
    expect(html, contains('<a href="https://www.modiin4u.co.il/"'));
    expect(html, isNot(contains('<u>')));
  });

  test('without the tidy-up it was one bold paragraph', () {
    final html = saved(docs);
    expect(html, isNot(contains('<h2>')));
    expect(html, startsWith('<p><strong>'));
  });

  test('ordinary HTML and Word-style bold pass through', () {
    expect(saved(cleanPastedHtml('<h2>כותרת</h2><p>טקסט <strong>מודגש</strong></p>')),
        '<h2>כותרת</h2><p>טקסט <strong>מודגש</strong></p>');
    expect(saved(cleanPastedHtml('<p class=MsoNormal><span style="font-weight:bold">מודגש</span> רגיל</p>')),
        '<p><strong>מודגש</strong> רגיל</p>');
  });

  // An article opened and edited came back with its paragraphs as one
  // (4 Nov), which also lost the article page's middle banner.
  test('an article keeps its paragraphs through the editor', () {
    expect(saved('<p>אחת</p><p>שתיים</p><p>שלוש</p>'), '<p>אחת</p><p>שתיים</p><p>שלוש</p>');
    expect(saved('<p>פתיחה</p><h3>כותרת</h3><p>טקסט</p><ul><li>פריט</li></ul><p>סוף</p>'),
        '<p>פתיחה</p><h3>כותרת</h3><p>טקסט</p><ul><li>פריט</li></ul><p>סוף</p>');
    // As the WordPress import wrote them: a line break between paragraphs,
    // attributes on them, bold inside.
    expect(saved('<p data-path-to-node="1"><b>מודגש</b> ורגיל</p>\n<p data-path-to-node="2">שני</p>'),
        '<p><strong>מודגש</strong> ורגיל</p><p>שני</p>');
  });

  // WhatsApp copies plain text with its own marks (the client, 27 Nov).
  group('WhatsApp text', () {
    test('bold and italic marks become bold and italic', () {
      const text = '*הודעה חשובה* לתושבים\nהכביש ייסגר _מחר_ בבוקר';
      expect(hasWhatsAppMarks(text), isTrue);
      expect(saved(cleanPastedHtml(whatsAppTextToHtml(text))),
          '<p><strong>הודעה חשובה</strong> לתושבים</p><p>הכביש ייסגר <em>מחר</em> בבוקר</p>');
    });

    test('blank lines are dropped; bold italic together', () {
      expect(saved(cleanPastedHtml(whatsAppTextToHtml('ראשון\n\n*_שניהם_* כאן'))),
          '<p>ראשון</p><p><strong><em>שניהם</em></strong> כאן</p>');
    });

    test('asterisks and underscores that are not marks stay as typed', () {
      for (final t in ['file_name_2.pdf', '5*3*2 = 30', 'a * b * c', '* not bold*', 'ללא סימנים']) {
        expect(hasWhatsAppMarks(t), isFalse, reason: t);
      }
    });

    test('text is escaped, not read as HTML', () {
      expect(saved(cleanPastedHtml(whatsAppTextToHtml('*<b>x</b>* & y'))),
          '<p><strong>&lt;b&gt;x&lt;&#47;b&gt;</strong> &amp; y</p>');
    });
  });
}
