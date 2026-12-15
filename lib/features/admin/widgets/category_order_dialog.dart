import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../shared/widgets/network_photo.dart';
import '../../businesses/models/business.dart' show promotedNow;
import '../admin_language.dart';
import '../providers/admin_category_order_provider.dart';
import '../ui/admin_kit.dart';

/// Categories → "סדר העסקים": which businesses open a category's page, and
/// in what order (the client, 15 Dec). The placed ones are dragged into
/// order at the top; under them, every other business as the site lists it
/// by itself, with a pin to give it a place.
class CategoryOrderDialog extends StatefulWidget {
  final String categoryId;
  final String categoryName;
  const CategoryOrderDialog({super.key, required this.categoryId, required this.categoryName});

  @override
  State<CategoryOrderDialog> createState() => _CategoryOrderDialogState();
}

class _CategoryOrderDialogState extends State<CategoryOrderDialog> {
  List<Map<String, dynamic>> _placed = [];
  List<Map<String, dynamic>> _rest = [];
  String _search = '';
  bool _loading = true;
  bool _saving = false;
  bool _changed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final order = await fetchCategoryOrder(widget.categoryId);
      if (!mounted) return;
      setState(() {
        _placed = order.placed;
        _rest = order.rest;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = tr('טעינת העסקים נכשלה: ${_text(e)}', 'Loading the businesses failed: ${_text(e)}');
      });
    }
  }

  static String _text(Object e) => e is PostgrestException
      ? (e.code == '42501' ? tr('אין הרשאה', 'no permission') : e.message)
      : '$e';

  void _pin(Map<String, dynamic> b) => setState(() {
    _rest.remove(b);
    _placed.add(b);
    _changed = true;
  });

  /// Back to the top of the others; where the site itself puts it shows the
  /// next time the list is opened.
  void _unpin(Map<String, dynamic> b) => setState(() {
    _placed.remove(b);
    _rest.insert(0, b);
    _changed = true;
  });

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await saveCategoryOrder(
        widget.categoryId,
        [for (final b in _placed) b['id'] as String],
        categoryName: widget.categoryName,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = tr('השמירה נכשלה: ${_text(e)}', 'Saving failed: ${_text(e)}');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = AdminKit.of(context);
    final q = _search.trim().toLowerCase();
    final rest = q.isEmpty
        ? _rest
        : _rest.where((b) => (b['name'] as String? ?? '').toLowerCase().contains(q)).toList();

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 760),
        child: Directionality(
          textDirection: adminDir,
          child: Column(
            children: [
              Container(
                color: AppColors.navy,
                padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('סדר העסקים: ${widget.categoryName}', 'Business order: ${widget.categoryName}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white, size: 20),
                      tooltip: tr('סגירה', 'Close'),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : CustomScrollView(
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                            sliver: SliverList.list(
                              children: [
                                Text(tr('לפי הסדר שקבעתם', 'In the order you set'), style: k.body.copyWith(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(
                                  tr(
                                    'עסקים אלה פותחים את עמוד הקטגוריה. גררו כדי לשנות את הסדר. הסדר חל על קטגוריה זו בלבד.',
                                    'These open the category\'s page. Drag to change the order. It applies to this category only.',
                                  ),
                                  style: k.hint.copyWith(fontSize: 12),
                                ),
                                if (_placed.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 12),
                                    child: Text(
                                      tr('עדיין לא נקבע סדר. הוסיפו עסק מהרשימה שלמטה.', 'No order set yet. Add a business from the list below.'),
                                      style: k.hint,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverReorderableList(
                              itemCount: _placed.length,
                              onReorder: (from, to) => setState(() {
                                final b = _placed.removeAt(from);
                                _placed.insert(to > from ? to - 1 : to, b);
                                _changed = true;
                              }),
                              itemBuilder: (_, i) => ReorderableDelayedDragStartListener(
                                key: ValueKey(_placed[i]['id']),
                                index: i,
                                child: _row(
                                  _placed[i],
                                  leading: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ReorderableDragStartListener(
                                        index: i,
                                        child: const MouseRegion(
                                          cursor: SystemMouseCursors.grab,
                                          child: Padding(
                                            padding: EdgeInsets.all(8),
                                            child: Icon(Icons.drag_indicator, size: 18, color: AppColors.grayLight),
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 24,
                                        child: Text('${i + 1}', textAlign: TextAlign.center, style: k.body.copyWith(fontWeight: FontWeight.w700)),
                                      ),
                                    ],
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.close, size: 18),
                                    tooltip: tr('הסרה מהסדר', 'Remove from the order'),
                                    onPressed: () => _unpin(_placed[i]),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                            sliver: SliverList.list(
                              children: [
                                Text(tr('כל השאר', 'Everyone else'), style: k.body.copyWith(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(
                                  tr('מופיעים אחריהם: קודם המקודמים, ואז לפי הסדר הרגיל.', 'Listed after them: the promoted first, then the usual order.'),
                                  style: k.hint.copyWith(fontSize: 12),
                                ),
                                const SizedBox(height: 10),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: AdminSearchField(
                                    hint: tr('חיפוש עסק...', 'Search businesses...'),
                                    onChanged: (v) => setState(() => _search = v),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                            sliver: SliverList.builder(
                              itemCount: rest.length,
                              itemBuilder: (_, i) => _row(
                                rest[i],
                                trailing: IconButton(
                                  icon: const Icon(Icons.add, size: 20),
                                  tooltip: tr('הוספה לסדר', 'Add to the order'),
                                  onPressed: () => _pin(rest[i]),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
                child: Row(
                  children: [
                    Expanded(
                      child: _error == null
                          ? const SizedBox()
                          : Text(_error!, maxLines: 3, overflow: TextOverflow.ellipsis, style: k.hint.copyWith(color: k.danger)),
                    ),
                    AdminButton.secondary(label: tr('ביטול', 'Cancel'), onPressed: () => Navigator.pop(context)),
                    const SizedBox(width: 8),
                    AdminButton(label: tr('שמור', 'Save'), busy: _saving, onPressed: _changed && !_saving ? _save : null),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(Map<String, dynamic> b, {Widget? leading, required Widget trailing}) {
    final k = AdminKit.of(context);
    final live = b['status'] == 'active' && b['kind'] == 'business';
    return Material(
      color: Colors.white,
      child: Container(
        height: 52,
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
        child: Row(
          children: [
            ?leading,
            const SizedBox(width: 8),
            NetworkPhoto(
              url: (b['cover_url'] ?? b['og_image_url']) as String?,
              width: 44,
              height: 34,
              radius: BorderRadius.circular(4),
              icon: Icons.storefront_outlined,
              iconSize: 16,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(b['name'] as String? ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: k.body),
            ),
            if (promotedNow(b)) ...[const SizedBox(width: 8), AdminPill(tr('מקודם', 'Promoted'), k.warning)],
            if (!live) ...[const SizedBox(width: 8), AdminPill(tr('לא מוצג באתר', 'Not on the site'), k.muted)],
            trailing,
          ],
        ),
      ),
    );
  }
}
