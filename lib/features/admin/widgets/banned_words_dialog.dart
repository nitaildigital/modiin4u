import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../admin_language.dart';
import '../providers/admin_recommendations_provider.dart';

/// The blocked words, edited by the client. A post, comment or review with
/// one waits for approval; a name with one is refused (00098).
Future<void> showBannedWords(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => Directionality(textDirection: adminDir, child: const _BannedWordsDialog()),
);

class _BannedWordsDialog extends ConsumerStatefulWidget {
  const _BannedWordsDialog();

  @override
  ConsumerState<_BannedWordsDialog> createState() => _BannedWordsDialogState();
}

class _BannedWordsDialogState extends ConsumerState<_BannedWordsDialog> {
  final _word = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _word.dispose();
    super.dispose();
  }

  Future<void> _write(Future<void> Function() write) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await write();
    } catch (e) {
      _error = '$e'.contains('23505')
          ? tr('המילה כבר ברשימה', 'That word is already on the list')
          : tr('הפעולה נכשלה: $e', 'The action failed: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _add() {
    final word = _word.text.trim().toLowerCase();
    if (_busy) return;
    if (word.length < 2) {
      setState(() => _error = tr('לפחות שתי אותיות', 'At least two letters'));
      return;
    }
    _write(() async {
      await ref.read(adminBannedWordsProvider.notifier).create({'word': word});
      _word.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final words = ref.watch(adminBannedWordsProvider);
    final hint = TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, height: 1.5, color: AppColors.adminTextLight);
    return AlertDialog(
      backgroundColor: Colors.white,
      title: Text(tr('מילים חסומות', 'Blocked words'), style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 18, fontWeight: FontWeight.w600)),
      content: SizedBox(
        width: 460,
        height: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('המלצה, תגובה או ביקורת שיש בה מילה מהרשימה ממתינה לאישור. שם משתמש עם מילה כזו נדחה. נבדקות מילים שלמות בלבד.',
                 'A recommendation, comment or review containing a listed word waits for approval. A user name containing one is refused. Only whole words count.'),
              style: hint,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _word,
                    onSubmitted: (_) => _add(),
                    decoration: InputDecoration(labelText: tr('מילה או ביטוי', 'Word or phrase'), errorText: _error, errorMaxLines: 3),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _busy || !words.hasValue ? null : _add, child: Text(tr('הוספה', 'Add'))),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: words.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(tr('לא ניתן לטעון את הרשימה (ייתכן שעדכון מסד הנתונים 00098 עוד לא הופעל)', 'Could not load the list (database update 00098 may not be applied yet)'), textAlign: TextAlign.center, style: hint),
                      const SizedBox(height: 6),
                      Text('$e', textAlign: TextAlign.center, style: hint, maxLines: 4, overflow: TextOverflow.ellipsis),
                      TextButton(onPressed: () => ref.read(adminBannedWordsProvider.notifier).load(), child: Text(tr('נסה שוב', 'Try again'))),
                    ],
                  ),
                ),
                data: (rows) => rows.isEmpty
                    ? Center(child: Text(tr('הרשימה ריקה', 'The list is empty'), style: hint))
                    : ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (_, i) => ListTile(
                          dense: true,
                          title: Text(rows[i]['word'] as String? ?? '', style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 14)),
                          trailing: IconButton(
                            tooltip: tr('הסרה', 'Remove'),
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: _busy
                                ? null
                                : () => _write(() => ref.read(adminBannedWordsProvider.notifier).remove(rows[i]['id'] as String)),
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('סגירה', 'Close')))],
    );
  }
}
