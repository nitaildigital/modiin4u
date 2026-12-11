import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/network_photo.dart';
import '../admin_language.dart';
import '../providers/admin_authors_provider.dart';
import '../ui/admin_kit.dart';
import '../widgets/admin_form_pickers.dart';
import '../widgets/image_upload_field.dart';

/// Articles → Authors: who writes the stories (the client's Discover & AI
/// tasks, 10 Dec). Google judges a story by its author, and each author has
/// a page on the site (`/author/<slug>/`) that the story's byline links to.
///
/// The newsroom, "מערכת מודיעין בשבילך", is the default: the author of every
/// article that names none, so it cannot be hidden. Any other author is
/// hidden rather than deleted (the client's rule: removal can be undone);
/// a hidden author's page leaves the site and their articles show the
/// newsroom until they are shown again.
class AdminAuthorsPage extends ConsumerWidget {
  const AdminAuthorsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = AdminKit.of(context);
    final rows = ref.watch(adminAuthorsProvider);
    return AdminEditorPage(
      title: tr('כותבים', 'Authors'),
      onClose: () => Navigator.pop(context),
      actions: [
        AdminButton(
          label: tr('כותב חדש', 'New author'),
          icon: Icons.add,
          onPressed: () => _edit(context, ref, null),
        ),
      ],
      main: [
        AdminCard(
          child: rows.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text(
              tr('שגיאה בטעינת הכותבים: ${adminErrorText(e)}', 'Error loading the authors: ${adminErrorText(e)}'),
              style: k.body.copyWith(color: k.danger),
            ),
            data: (list) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, a) in list.indexed) ...[
                  if (i > 0) Divider(height: 1, color: k.border),
                  _AuthorRow(
                    row: a,
                    onEdit: () => _edit(context, ref, a),
                    onShow: a['is_default'] == true ? null : (on) => _setShown(context, ref, a, on),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
      side: [
        AdminCard(
          title: tr('איך זה עובד', 'How it works'),
          child: Text(
            tr(
              'בכל כתבה בוחרים כותב (בעריכת הכתבה, "כותב, מקור וקרדיט"). שמו מופיע מתחת לכותרת ומקשר לעמוד שלו באתר, '
                  'עם התמונה, התיאור, הקישורים וכל הכתבות שלו. כתבה בלי כותב מוצגת כשל "מערכת מודיעין בשבילך". '
                  'כותב שמסתירים יורד מהאתר וכתבותיו מוצגות כשל המערכת, עד שמציגים אותו שוב.',
              'Each article names its author (in the article editor, "Author, source and credit"). The name shows under the headline '
                  'and links to the author\'s page on the site, with the photo, bio, links and all their articles. An article with no author '
                  'shows "מערכת מודיעין בשבילך". A hidden author leaves the site and their articles show the newsroom, until shown again.',
            ),
            style: k.body.copyWith(fontSize: 13),
          ),
        ),
      ],
    );
  }

  void _edit(BuildContext context, WidgetRef ref, Map<String, dynamic>? row) {
    showDialog(context: context, builder: (_) => _AuthorEditor(existing: row));
  }

  Future<void> _setShown(BuildContext context, WidgetRef ref, Map<String, dynamic> row, bool on) async {
    try {
      await saveAuthor(row['id'] as String, {'is_active': on}, before: row);
      ref.invalidate(adminAuthorsProvider);
    } catch (e) {
      if (context.mounted) showAdminError(context, tr('השמירה נכשלה', 'Saving failed'), e);
    }
  }
}

class _AuthorRow extends StatelessWidget {
  final Map<String, dynamic> row;
  final VoidCallback onEdit;

  /// Null for the newsroom, which is always shown.
  final ValueChanged<bool>? onShow;

  const _AuthorRow({required this.row, required this.onEdit, required this.onShow});

  @override
  Widget build(BuildContext context) {
    final k = AdminKit.of(context);
    final shown = row['is_active'] as bool? ?? true;
    final role = (row['role'] as String? ?? '').trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          NetworkPhoto(
            url: row['avatar_url'] as String? ?? '',
            width: 44,
            height: 44,
            radius: BorderRadius.circular(22),
            icon: Icons.person_outline,
            iconSize: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(row['name'] as String? ?? '', style: k.body.copyWith(fontWeight: FontWeight.w600, color: shown ? k.ink : k.muted)),
                    ),
                    if (row['is_default'] == true) ...[
                      const SizedBox(width: 8),
                      AdminPill(tr('ברירת מחדל', 'Default'), k.accent),
                    ],
                    if (!shown) ...[
                      const SizedBox(width: 8),
                      AdminPill(tr('מוסתר', 'Hidden'), k.muted),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  [if (role.isNotEmpty) role, '/author/${row['slug']}/'].join(' · '),
                  style: k.hint.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          if (onShow != null)
            Tooltip(
              message: shown ? tr('מוצג באתר', 'Shown on the site') : tr('מוסתר', 'Hidden'),
              child: Switch(value: shown, onChanged: onShow),
            ),
          IconButton(
            tooltip: tr('עריכה', 'Edit'),
            icon: Icon(Icons.edit_outlined, size: 18, color: k.inkSoft),
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}

class _AuthorEditor extends ConsumerStatefulWidget {
  final Map<String, dynamic>? existing;
  const _AuthorEditor({this.existing});

  @override
  ConsumerState<_AuthorEditor> createState() => _AuthorEditorState();
}

class _AuthorEditorState extends ConsumerState<_AuthorEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _slug;
  late final TextEditingController _role;
  late final TextEditingController _bio;
  late final TextEditingController _avatar;
  late final TextEditingController _facebook;
  late final TextEditingController _linkedin;
  late final TextEditingController _email;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    String v(String key) => r?[key] as String? ?? '';
    _name = TextEditingController(text: v('name'));
    _slug = TextEditingController(text: v('slug'));
    _role = TextEditingController(text: v('role'));
    _bio = TextEditingController(text: v('bio'));
    _avatar = TextEditingController(text: v('avatar_url'));
    _facebook = TextEditingController(text: v('facebook'));
    _linkedin = TextEditingController(text: v('linkedin'));
    _email = TextEditingController(text: v('email'));
  }

  @override
  void dispose() {
    for (final c in [_name, _slug, _role, _bio, _avatar, _facebook, _linkedin, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _link(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty || RegExp(r'^https://\S+$').hasMatch(t)) return null;
    return tr('קישור מלא, מתחיל ב-https://', 'A full link, starting with https://');
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    String? text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final fields = <String, dynamic>{
      'name': _name.text.trim(),
      'slug': _slug.text.trim(),
      'role': text(_role),
      'bio': text(_bio),
      'avatar_url': text(_avatar),
      'facebook': text(_facebook),
      'linkedin': text(_linkedin),
      'email': text(_email),
    };
    final r = widget.existing;
    // Only what changed, so a save does not rewrite what someone else did.
    final changed = r == null
        ? fields
        : {for (final e in fields.entries) if (r[e.key] != e.value) e.key: e.value};
    if (r != null && changed.isEmpty) {
      Navigator.pop(context);
      return;
    }
    setState(() => _saving = true);
    try {
      await saveAuthor(r?['id'] as String?, changed, before: r);
      ref.invalidate(adminAuthorsProvider);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = tr('השמירה נכשלה: ${adminErrorText(e)}', 'Saving failed: ${adminErrorText(e)}'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = AdminKit.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Directionality(
          textDirection: adminDir,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.existing == null ? tr('כותב חדש', 'New author') : tr('עריכת כותב', 'Edit author'), style: k.title.copyWith(fontSize: 18)),
                  const SizedBox(height: 18),
                  AdminField(
                    label: tr('שם *', 'Name *'),
                    controller: _name,
                    validator: (v) => (v ?? '').trim().isEmpty ? tr('שדה חובה', 'Required field') : null,
                  ),
                  AdminField(
                    label: tr('כתובת העמוד (slug) *', 'Page address (slug) *'),
                    controller: _slug,
                    hint: 'nitai-levi',
                    helper: tr('באותיות אנגליות קטנות, ספרות ומקפים. העמוד: /author/<slug>/', 'Lower-case English letters, digits and hyphens. The page: /author/<slug>/'),
                    textDirection: TextDirection.ltr,
                    validator: (v) => authorSlugPattern.hasMatch((v ?? '').trim())
                        ? null
                        : tr('אותיות אנגליות קטנות, ספרות ומקפים בלבד', 'Lower-case English letters, digits and hyphens only'),
                  ),
                  AdminField(label: tr('תפקיד', 'Role'), controller: _role, hint: tr('למשל: עורך ראשי', 'e.g. Editor-in-chief')),
                  AdminField(label: tr('תיאור קצר', 'Short bio'), controller: _bio, maxLines: 4),
                  ImageUploadField(label: tr('תמונה', 'Photo'), controller: _avatar, folder: 'authors'),
                  const SizedBox(height: 16),
                  AdminField(
                    label: 'Facebook',
                    controller: _facebook,
                    hint: 'https://www.facebook.com/…',
                    textDirection: TextDirection.ltr,
                    validator: _link,
                  ),
                  AdminField(
                    label: 'LinkedIn',
                    controller: _linkedin,
                    hint: 'https://www.linkedin.com/in/…',
                    textDirection: TextDirection.ltr,
                    validator: _link,
                  ),
                  AdminField(
                    label: tr('אימייל (מוצג בעמוד הכותב)', 'E-mail (shown on the author\'s page)'),
                    controller: _email,
                    textDirection: TextDirection.ltr,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      final t = (v ?? '').trim();
                      return t.isEmpty || RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(t)
                          ? null
                          : tr('כתובת אימייל לא תקינה', 'Not a valid e-mail address');
                    },
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: k.body.copyWith(color: k.danger, fontSize: 13)),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AdminButton(label: tr('ביטול', 'Cancel'), primary: false, onPressed: () => Navigator.pop(context)),
                      const SizedBox(width: 8),
                      AdminButton(
                        label: tr('שמירה', 'Save'),
                        icon: Icons.check,
                        busy: _saving,
                        onPressed: _saving ? null : _save,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
