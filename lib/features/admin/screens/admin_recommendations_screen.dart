import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/time/israel_time.dart';
import '../admin_language.dart';
import '../providers/admin_recommendations_provider.dart';
import '../ui/admin_kit.dart';
import '../widgets/admin_load_error.dart';
import '../widgets/banned_words_dialog.dart';
import '../widgets/post_view.dart';

/// Why a recommendation was turned down. The author is sent the text itself,
/// so each is in both languages.
const _rejectReasons = [
  'לא המלצה · Not a recommendation',
  'לא קשור לנושא · Off-topic',
  'בעיה בתמונה · Photo issue',
  'חשד לקידום עצמי · Suspected self-promotion',
  'תוכן פוגעני · Offensive',
];

/// Residents' recommendations: the approval queue, and what was decided.
class AdminRecommendationsScreen extends ConsumerStatefulWidget {
  const AdminRecommendationsScreen({super.key});

  @override
  ConsumerState<AdminRecommendationsScreen> createState() => _AdminRecommendationsScreenState();
}

class _AdminRecommendationsScreenState extends ConsumerState<AdminRecommendationsScreen> {
  String _status = 'pending';
  final _search = TextEditingController();

  /// Posts with a write in flight, so a second click cannot race the first.
  final _busy = <String>{};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setStatus(String status) {
    setState(() => _status = status);
    ref.read(adminRecommendationsProvider.notifier).setStatusFilter(status);
  }

  Future<void> _run(String id, Future<void> Function() write, String done) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy.add(id));
    try {
      await write();
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(backgroundColor: AppColors.error, content: Text(tr('הפעולה נכשלה: $e', 'The action failed: $e'))),
      );
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  Future<void> _reject(String id) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: adminDir,
        child: SimpleDialog(
          title: Text(tr('סיבת הדחייה', 'Reason for rejecting')),
          children: [
            for (final r in _rejectReasons)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, r),
                child: Text(r, style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 14)),
              ),
          ],
        ),
      ),
    );
    if (reason == null || !mounted) return;
    await _run(
      id,
      () => ref.read(adminRecommendationsProvider.notifier).reject(id, reason),
      tr('ההמלצה נדחתה', 'Recommendation rejected'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminRecommendationsProvider);
    final notifier = ref.read(adminRecommendationsProvider.notifier);
    final rows = async.valueOrNull ?? const <Map<String, dynamic>>[];
    final authors = {for (final r in rows) r['author_id'] as String}.toList()..sort();
    final history = authors.isEmpty
        ? const <String, Map<String, int>>{}
        : ref.watch(adminPostHistoryProvider(authors.join(','))).valueOrNull ?? const <String, Map<String, int>>{};

    return Column(
      children: [
        AdminListToolbar(
          search: AdminSearchField(
            controller: _search,
            width: 260,
            hint: tr('חיפוש לפי שם, טקסט או מקום...', 'Search by name, text or place...'),
            onChanged: (v) => notifier.setSearch(v.trim().isEmpty ? null : v.trim()),
          ),
          filters: [
            for (final (value, label) in [
              ('pending', tr('ממתין', 'Pending')),
              ('approved', tr('מאושר', 'Approved')),
              ('rejected', tr('נדחה', 'Rejected')),
              ('hidden', tr('מוסתר', 'Hidden')),
            ])
              AdminFilterChip(label, _status == value, () => _setStatus(value)),
          ],
          count: async.hasValue ? '${notifier.totalCount}' : null,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, size: 18),
              tooltip: tr('רענון', 'Refresh'),
              onPressed: () => notifier.load(),
            ),
            AdminToolbarButton(
              label: tr('מילים חסומות', 'Blocked words'),
              icon: Icons.block,
              primary: false,
              onPressed: () => showBannedWords(context),
            ),
          ],
        ),
        Expanded(
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            // Before 00098 is applied there is no table to read.
            error: (e, _) => AdminLoadError(
              message: tr('לא ניתן לטעון את ההמלצות (ייתכן שעדכון מסד הנתונים 00098 עוד לא הופעל)', 'Could not load the recommendations (database update 00098 may not be applied yet)'),
              error: e,
              onRetry: () => notifier.load(),
            ),
            data: (rows) => rows.isEmpty
                ? Center(child: Text(tr('אין המלצות כאן', 'No recommendations here'), style: TextStyle(fontFamily: AppFonts.rubik, color: AppColors.adminTextLight)))
                : ListView.builder(
                    itemCount: rows.length + (notifier.hasMore ? 1 : 0),
                    itemBuilder: (_, i) => i == rows.length
                        ? Padding(
                            padding: const EdgeInsets.all(12),
                            child: Center(child: OutlinedButton(onPressed: notifier.loadMore, child: Text(tr('טען עוד', 'Load more')))),
                          )
                        : _tile(rows[i], history[rows[i]['author_id']]),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _tile(Map<String, dynamic> p, Map<String, int>? history) {
    final k = AdminKit.of(context);
    final id = p['id'] as String;
    final authorId = p['author_id'] as String;
    final status = p['status'] as String? ?? 'pending';
    final author = p['profiles'] as Map?;
    final restricted = author?['posts_need_approval'] == true;
    final name = (p['author_name'] as String?)?.trim() ?? '';
    final reports = (p['report_count'] as num?)?.toInt() ?? 0;
    final reason = p['reject_reason'] as String?;
    final hold = switch (p['hold_reason']) {
      'first' => tr('פרסום ראשון', 'First post'),
      'filter' => tr('מילה חסומה', 'Blocked word'),
      'new_place' => tr('מקום חדש', 'New place'),
      'restricted' => tr('משתמש מוגבל', 'Restricted user'),
      'reports' => tr('דיווחים', 'Reports'),
      _ => null,
    };
    final created = israelFromStored(p['created_at'] as String?);
    final busy = _busy.contains(id);
    final small = TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, color: AppColors.adminTextLight);
    final notifier = ref.read(adminRecommendationsProvider.notifier);

    return AdminTableRow(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(name.isEmpty ? tr('ללא שם', 'Untitled') : name, style: TextStyle(fontFamily: AppFonts.rubik, fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.adminTextDark)),
                    if (hold != null && status == 'pending') AdminPill(hold, k.warning),
                    if (reports > 0) AdminPill(tr('דיווחים: $reports', 'Reports: $reports'), k.danger),
                    if (restricted) AdminPill(tr('באישור בלבד', 'Needs approval'), k.muted),
                    if (author?['is_banned'] == true) AdminPill(tr('חסום', 'Blocked'), k.danger),
                  ],
                ),
                if (history != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    tr(
                      'היסטוריה: ${history['approved'] ?? 0} אושרו, ${history['rejected'] ?? 0} נדחו, ${history['hidden'] ?? 0} הוסתרו, ${history['pending'] ?? 0} ממתינות',
                      'History: ${history['approved'] ?? 0} approved, ${history['rejected'] ?? 0} rejected, ${history['hidden'] ?? 0} hidden, ${history['pending'] ?? 0} pending',
                    ),
                    style: small,
                  ),
                ],
                const SizedBox(height: 6),
                PostView(p),
                if (status == 'rejected' && reason != null) ...[
                  const SizedBox(height: 4),
                  Text(reason, style: small.copyWith(color: k.danger)),
                ],
                if (created != null) ...[
                  const SizedBox(height: 4),
                  Text('${created.day}/${created.month}/${created.year}', style: small),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: restricted
                    ? tr('ביטול ההגבלה על הכותב', 'Lift the restriction on this author')
                    : tr('הגבלת הכותב: כל המלצה תמתין לאישור', 'Restrict this author: every post waits for approval'),
                icon: Icon(restricted ? Icons.lock_open_outlined : Icons.lock_outline, color: AppColors.adminTextLight),
                onPressed: busy
                    ? null
                    : () => _run(
                        id,
                        () => notifier.setRestricted(authorId, !restricted),
                        restricted ? tr('ההגבלה בוטלה', 'Restriction lifted') : tr('הכותב הוגבל', 'Author restricted'),
                      ),
              ),
              if (status != 'approved')
                IconButton(
                  tooltip: tr('אישור', 'Approve'),
                  icon: const Icon(Icons.check, color: AppColors.success),
                  onPressed: busy ? null : () => _run(id, () => notifier.approve(id), tr('ההמלצה אושרה', 'Recommendation approved')),
                ),
              if (status != 'rejected')
                IconButton(
                  tooltip: tr('דחייה', 'Reject'),
                  icon: const Icon(Icons.close, color: AppColors.error),
                  onPressed: busy ? null : () => _reject(id),
                ),
              if (status != 'hidden')
                IconButton(
                  tooltip: tr('הסתרה', 'Hide'),
                  icon: const Icon(Icons.visibility_off_outlined, color: AppColors.adminTextLight),
                  onPressed: busy ? null : () => _run(id, () => notifier.hide(id), tr('ההמלצה הוסתרה', 'Recommendation hidden')),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
