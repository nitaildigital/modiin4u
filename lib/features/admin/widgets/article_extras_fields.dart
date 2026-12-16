import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_config.dart';
import '../admin_language.dart';
import '../ui/admin_kit.dart';
import 'admin_events_form_fields.dart';

// What migration 00097 added to a story, as its editor fills it in: the
// "בקצרה" points and the poll; and the businesses it shows a card of, whose
// table (`article_businesses`) was always there with nothing writing it.

// ─── In short ───

/// `articles.key_points`: up to three lines.
class ArticleKeyPoints {
  static const count = 3;

  final List<TextEditingController> lines;

  ArticleKeyPoints(Object? saved)
      : lines = [
          // A story with more than three, however it came to be, keeps them.
          for (var i = 0; i < max(count, saved is List ? saved.length : 0); i++)
            TextEditingController(text: saved is List && i < saved.length ? '${saved[i]}' : ''),
        ];

  List<String> toList() => [
    for (final c in lines)
      if (c.text.trim().isNotEmpty) c.text.trim(),
  ];

  void dispose() {
    for (final c in lines) {
      c.dispose();
    }
  }
}

class ArticleKeyPointsFields extends StatelessWidget {
  final ArticleKeyPoints controller;
  const ArticleKeyPointsFields({super.key, required this.controller});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, c) in controller.lines.indexed)
        AdminField(label: tr('נקודה ${i + 1}', 'Point ${i + 1}'), controller: c),
    ],
  );
}

// ─── The poll ───

/// `articles.poll`: `{id, question, options: [{id, text}]}`, or null.
///
/// Votes are kept by the poll's id and the answer's, so both stay as they
/// are when the wording is corrected; a new poll or answer gets its own.
class ArticlePollController extends ChangeNotifier {
  static const minOptions = 2, maxOptions = 4;

  String _id;
  final question = TextEditingController();
  final options = <({String id, TextEditingController text})>[];

  /// Whether the story has a poll at all; off saves none.
  bool on;

  ArticlePollController(Object? saved)
      : on = saved is Map,
        _id = saved is Map && saved['id'] is String ? saved['id'] as String : _newId() {
    if (saved is! Map) return;
    question.text = saved['question'] as String? ?? '';
    final list = saved['options'];
    for (final o in list is List ? list : const []) {
      if (o is! Map) continue;
      options.add((id: '${o['id']}', text: TextEditingController(text: o['text'] as String? ?? '')));
    }
  }

  static String _newId() {
    const letters = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final r = Random.secure();
    return [for (var i = 0; i < 10; i++) letters[r.nextInt(letters.length)]].join();
  }

  void start() {
    on = true;
    while (options.length < minOptions) {
      options.add((id: _newId(), text: TextEditingController()));
    }
    notifyListeners();
  }

  /// Takes the poll off the story. One started again afterwards is another
  /// poll, and starts from no votes.
  void clear() {
    on = false;
    _id = _newId();
    question.clear();
    // Cleared, not disposed: the fields are still on screen for this frame.
    options.clear();
    notifyListeners();
  }

  void addOption() {
    if (options.length >= maxOptions) return;
    options.add((id: _newId(), text: TextEditingController()));
    notifyListeners();
  }

  void removeOption(int i) {
    options.removeAt(i);
    notifyListeners();
  }

  List<({String id, String text})> get _filled => [
    for (final o in options)
      if (o.text.text.trim().isNotEmpty) (id: o.id, text: o.text.text.trim()),
  ];

  bool get _empty => !on || (question.text.trim().isEmpty && _filled.isEmpty);

  /// Why it cannot be saved as it is, or null.
  String? get problem {
    if (_empty) return null;
    if (question.text.trim().isEmpty) return tr('לסקר חסרה שאלה.', 'The poll has no question.');
    if (_filled.length < minOptions) {
      return tr('לסקר צריך לפחות שתי תשובות.', 'The poll needs at least two answers.');
    }
    return null;
  }

  Map<String, dynamic>? toJson() => _empty
      ? null
      : {
          'id': _id,
          'question': question.text.trim(),
          'options': [
            for (final o in _filled) {'id': o.id, 'text': o.text},
          ],
        };

  @override
  void dispose() {
    question.dispose();
    for (final o in options) {
      o.text.dispose();
    }
    super.dispose();
  }
}

class ArticlePollFields extends StatefulWidget {
  final ArticlePollController controller;

  /// The story, for its votes; null for one not yet created.
  final String? articleId;
  const ArticlePollFields({super.key, required this.controller, this.articleId});

  @override
  State<ArticlePollFields> createState() => _ArticlePollFieldsState();
}

class _ArticlePollFieldsState extends State<ArticlePollFields> {
  /// Votes by answer id; null until known, and for a story that is not out.
  Map<String, int>? _votes;

  @override
  void initState() {
    super.initState();
    if (widget.controller.on && widget.articleId != null) _loadVotes();
  }

  Future<void> _loadVotes() async {
    try {
      final r = await SupabaseConfig.client.rpc('article_poll_results', params: {'p_article': widget.articleId});
      if (!mounted || r is! Map) return;
      setState(() => _votes = {
        for (final e in r.entries)
          if (e.value is num) '${e.key}': (e.value as num).toInt(),
      });
    } catch (e) {
      // The counts are an extra: the poll is edited without them.
      debugPrint('Poll votes: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = AdminKit.of(context);
    final p = widget.controller;
    return ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        if (!p.on) {
          return Align(
            alignment: AlignmentDirectional.centerStart,
            child: AdminButton.secondary(label: tr('הוספת סקר', 'Add a poll'), icon: Icons.add, onPressed: p.start),
          );
        }
        final votes = _votes;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminField(label: tr('שאלה', 'Question'), controller: p.question),
            for (final (i, o) in p.options.indexed)
              Row(
                key: ValueKey(o.id),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AdminField(
                      label: tr('תשובה ${i + 1}', 'Answer ${i + 1}'),
                      controller: o.text,
                      helper: votes?[o.id] == null ? null : tr('${votes![o.id]} הצבעות', '${votes[o.id]} votes'),
                    ),
                  ),
                  if (p.options.length > ArticlePollController.minOptions)
                    Padding(
                      // Level with the field, below its label.
                      padding: const EdgeInsets.only(top: 24),
                      child: IconButton(
                        tooltip: tr('הסרת התשובה', 'Remove this answer'),
                        icon: Icon(Icons.close, size: 18, color: k.muted),
                        onPressed: () => p.removeOption(i),
                      ),
                    ),
                ],
              ),
            if ((votes?.values.fold<int>(0, (a, b) => a + b) ?? 0) > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  tr('כבר הצביעו בסקר. תיקון ניסוח שומר את הקולות; לשאלה אחרת הסירו את הסקר והוסיפו חדש.',
                      'People have voted. Correcting the wording keeps the votes; for another question, remove the poll and add a new one.'),
                  style: k.hint,
                ),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (p.options.length < ArticlePollController.maxOptions)
                  AdminButton.secondary(label: tr('הוספת תשובה', 'Add an answer'), icon: Icons.add, onPressed: p.addOption),
                AdminButton.secondary(
                  label: tr('הסרת הסקר', 'Remove the poll'),
                  danger: true,
                  onPressed: () {
                    setState(() => _votes = null);
                    p.clear();
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

// ─── The businesses in the story ───

/// The story's businesses, id to name, chosen one at a time from the same
/// list the deal and event editors use.
class ArticleBusinessesField extends StatelessWidget {
  final Map<String, String> businesses;
  final bool loading;

  /// Set when they could not be read; nothing can be changed until they are.
  final VoidCallback? onRetry;
  final ValueChanged<Map<String, String>> onChanged;

  const ArticleBusinessesField({
    super.key,
    required this.businesses,
    required this.loading,
    required this.onChanged,
    this.onRetry,
  });

  Future<void> _add(BuildContext context) async {
    final b = await showAdminBusinessPicker(context);
    if (b != null) onChanged({...businesses, b.id: b.name});
  }

  @override
  Widget build(BuildContext context) {
    final k = AdminKit.of(context);
    if (onRetry != null) {
      return Row(
        children: [
          Expanded(child: Text(tr('העסקים לא נטענו, ולא ישתנו בשמירה.', 'The businesses did not load, and saving will not change them.'), style: k.hint)),
          AdminButton.secondary(label: tr('נסה שוב', 'Try again'), onPressed: onRetry),
        ],
      );
    }
    if (loading) return Text(tr('טוען…', 'Loading…'), style: k.hint);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final b in businesses.entries)
          InputChip(
            label: Text(b.value.isEmpty ? tr('עסק לא נמצא', 'Business not found') : b.value, style: k.body),
            deleteIcon: const Icon(Icons.close, size: 16),
            deleteButtonTooltipMessage: tr('הסרה', 'Remove'),
            onDeleted: () => onChanged({...businesses}..remove(b.key)),
          ),
        AdminButton.secondary(label: tr('הוספת עסק', 'Add a business'), icon: Icons.add, onPressed: () => _add(context)),
      ],
    );
  }
}
