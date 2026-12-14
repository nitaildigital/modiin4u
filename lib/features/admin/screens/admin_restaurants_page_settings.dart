import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/theme/app_colors.dart';
import '../admin_language.dart';
import '../providers/admin_table_notifier.dart';
import '../ui/admin_kit.dart';

/// Businesses → "עמוד המסעדות": the title, the description and the opening
/// words of the site's main restaurants page, /search-rest-modiin/ (the
/// client, 13 Dec: they were written into the code). Kept as
/// `restaurants_page` in app_settings (00095); the site reads them within
/// two minutes. "{count}" in the opening words becomes the number of
/// restaurants. An empty title or description gives back WordPress's.
class AdminRestaurantsPageSettings extends StatefulWidget {
  const AdminRestaurantsPageSettings({super.key});

  @override
  State<AdminRestaurantsPageSettings> createState() => _AdminRestaurantsPageSettingsState();
}

class _AdminRestaurantsPageSettingsState extends State<AdminRestaurantsPageSettings> {
  static const _key = 'restaurants_page';
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _intro = TextEditingController();
  Map<String, dynamic>? _before;
  bool _loaded = false;
  Object? _loadError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _intro.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final row = await SupabaseConfig.client.from('app_settings').select('value').eq('key', _key).maybeSingle();
      final v = (row?['value'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        _before = v;
        _title.text = (v['title'] as String?) ?? '';
        _description.text = (v['description'] as String?) ?? '';
        _intro.text = (v['intro'] as String?) ?? '';
        _loaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final value = {
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'intro': _intro.text.trim(),
    };
    try {
      await SupabaseConfig.client.from('app_settings').upsert({'key': _key, 'value': value}, onConflict: 'key');
      await recordAdminAction(
        action: 'update',
        table: 'app_settings',
        fields: value,
        before: _before,
        label: tr('עמוד המסעדות', 'Restaurants page'),
      );
      messenger.showSnackBar(SnackBar(content: Text(tr('נשמר', 'Saved'))));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(tr('השמירה נכשלה: $e', 'Could not save: $e')), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = AdminKit.of(context);
    return AdminEditorPage(
      title: tr('עמוד המסעדות', 'Restaurants page'),
      onClose: () => Navigator.pop(context),
      actions: [
        AdminButton(
          label: tr('שמירה', 'Save'),
          icon: Icons.check,
          busy: _saving,
          onPressed: _loaded ? _save : null,
        ),
      ],
      main: [
        AdminCard(
          title: tr('/search-rest-modiin/ באתר', '/search-rest-modiin/ on the site'),
          subtitle: tr('עמוד המסעדות הראשי של האתר', "The site's main restaurants page"),
          child: _loadError != null
              ? Text(tr('לא ניתן לטעון את ההגדרות: $_loadError', 'Could not load the settings: $_loadError'), style: k.hint)
              : !_loaded
                  ? const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator(minHeight: 2))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AdminField(
                          label: tr('כותרת לגוגל (title)', 'Title for Google (title)'),
                          controller: _title,
                          helper: tr('ריק: הכותרת מהאתר הקודם.', 'Empty: the old site\'s title.'),
                        ),
                        AdminField(
                          label: tr('תיאור לגוגל (meta description)', 'Description for Google (meta description)'),
                          controller: _description,
                          maxLines: 3,
                          helper: tr('ריק: התיאור מהאתר הקודם.', 'Empty: the old site\'s description.'),
                        ),
                        AdminField(
                          label: tr('פתיח מעל הרשימות', 'Opening words above the lists'),
                          controller: _intro,
                          maxLines: 4,
                          helper: tr('{count} מוחלף במספר המסעדות באתר. ריק: בלי פתיח.',
                              '{count} becomes the number of restaurants on the site. Empty: no opening words.'),
                        ),
                      ],
                    ),
        ),
      ],
      side: const [],
    );
  }
}
