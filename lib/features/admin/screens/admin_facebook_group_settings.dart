import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/theme/app_colors.dart';
import '../admin_language.dart';
import '../providers/admin_table_notifier.dart';
import '../ui/admin_kit.dart';

/// Home builder → "קבוצת הפייסבוק": how many members the residents' Facebook
/// group has, for the "join" strip on the site's articles and business pages
/// (the client's brief, 15 Dec: one place to update it). Kept as
/// `facebook_group` in app_settings; the site reads it within two minutes,
/// and writes 54000 as "54 אלף" and "54K".
class AdminFacebookGroupSettings extends StatefulWidget {
  const AdminFacebookGroupSettings({super.key});

  @override
  State<AdminFacebookGroupSettings> createState() => _AdminFacebookGroupSettingsState();
}

class _AdminFacebookGroupSettingsState extends State<AdminFacebookGroupSettings> {
  static const _key = 'facebook_group';

  /// What the site shows until a number is saved here
  /// (site/src/lib/data/facebook-group.ts).
  static const _default = 54000;
  final _members = TextEditingController();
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
    _members.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final row = await SupabaseConfig.client.from('app_settings').select('value').eq('key', _key).maybeSingle();
      final v = (row?['value'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        _before = v;
        _members.text = '${v['members'] ?? _default}';
        _loaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    // "54,000" is how the number is written; only its digits are kept.
    final members = int.tryParse(_members.text.replaceAll(RegExp(r'[,\s]'), ''));
    if (members == null || members <= 0) {
      messenger.showSnackBar(SnackBar(
        content: Text(tr('יש להזין מספר, למשל 54000', 'Enter a number, such as 54000')),
        backgroundColor: AppColors.error,
      ));
      return;
    }
    setState(() => _saving = true);
    final value = {'members': members};
    try {
      await SupabaseConfig.client.from('app_settings').upsert({'key': _key, 'value': value}, onConflict: 'key');
      await recordAdminAction(
        action: 'update',
        table: 'app_settings',
        fields: value,
        before: _before,
        label: tr('קבוצת הפייסבוק', 'Facebook group'),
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
      title: tr('קבוצת הפייסבוק', 'Facebook group'),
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
          title: tr('שורת ההצטרפות באתר', 'The "join" strip on the site'),
          subtitle: tr('בראש כל כתבה וכל דף עסק', 'At the top of every article and business page'),
          child: _loadError != null
              ? Text(tr('לא ניתן לטעון את ההגדרות: $_loadError', 'Could not load the settings: $_loadError'), style: k.hint)
              : !_loaded
                  ? const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator(minHeight: 2))
                  : AdminField(
                      label: tr('מספר החברים בקבוצה', 'Members in the group'),
                      controller: _members,
                      keyboardType: TextInputType.number,
                      textDirection: TextDirection.ltr,
                      helper: tr('54000 מוצג באתר כ"54 אלף". מתעדכן תוך כשתי דקות.',
                          '54000 is shown on the site as "54K". Updates within about two minutes.'),
                    ),
        ),
      ],
      side: const [],
    );
  }
}
