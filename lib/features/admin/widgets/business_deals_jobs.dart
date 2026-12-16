import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/time/israel_time.dart';
import '../../jobs/models/job.dart';
import '../admin_language.dart';
import '../providers/admin_table_notifier.dart' show expectWritten, recordAdminAction, updateRow;
import '../providers/site_refresh.dart';
import '../screens/admin_offers_screen.dart' show openBusinessOfferEditor;
import '../ui/admin_kit.dart';
import 'admin_events_form_fields.dart';
import 'admin_load_error.dart';

// A business's deals and jobs, on its own editing screen (phase 2 of the
// mobile upgrade). The Deals and Jobs sections still list everyone's; here
// is one business's, with no business to choose. Every row is written as it
// is changed, not with the page's Save.

/// "14.10.2026" on Israel's clock, or empty.
String _day(Object? stored) {
  final d = israelFromStored(stored as String?);
  return d == null ? '' : '${d.day}.${d.month}.${d.year}';
}

bool _past(Object? stored) {
  final d = DateTime.tryParse(stored as String? ?? '');
  return d != null && d.isBefore(DateTime.now());
}

/// The rows both cards list: loading, a failure with a retry, none, or them.
class _Rows extends StatelessWidget {
  final Future<List<Map<String, dynamic>>> rows;
  final String empty;
  final VoidCallback onRetry;
  final Widget Function(Map<String, dynamic>) row;
  const _Rows({required this.rows, required this.empty, required this.onRetry, required this.row});

  @override
  Widget build(BuildContext context) {
    final k = AdminKit.of(context);
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: rows,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done && !snap.hasData) {
          return const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()));
        }
        if (snap.hasError) {
          return Row(
            children: [
              Expanded(child: Text(tr('הרשימה לא נטענה: ${snap.error}', 'The list did not load: ${snap.error}'), style: k.hint)),
              AdminButton.secondary(label: tr('נסה שוב', 'Try again'), onPressed: onRetry),
            ],
          );
        }
        final list = snap.data ?? const <Map<String, dynamic>>[];
        if (list.isEmpty) return Text(empty, style: k.hint);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, r) in list.indexed) ...[
              if (i > 0) Divider(height: 20, color: k.border),
              row(r),
            ],
          ],
        );
      },
    );
  }
}

// ─── Deals ───

class BusinessDealsCard extends StatefulWidget {
  final String businessId;
  final String businessName;
  const BusinessDealsCard({super.key, required this.businessId, required this.businessName});

  @override
  State<BusinessDealsCard> createState() => _BusinessDealsCardState();
}

class _BusinessDealsCardState extends State<BusinessDealsCard> {
  late Future<List<Map<String, dynamic>>> _rows = _load();

  /// The deal being switched, so it is not switched twice.
  String? _busy;

  Future<List<Map<String, dynamic>>> _load() async => List<Map<String, dynamic>>.from(
        await SupabaseConfig.client
            .from('offers')
            .select('*, businesses(name)')
            .eq('business_id', widget.businessId)
            .order('created_at', ascending: false),
      );

  void _reload() {
    if (!mounted) return;
    // In braces: setState refuses a callback that hands back a Future.
    setState(() {
      // The card shows a failure itself; one that comes before it is drawn
      // again is not an unhandled error.
      _rows = _load()..ignore();
    });
  }

  Future<void> _edit([Map<String, dynamic>? offer]) async {
    await openBusinessOfferEditor(
      context,
      businessId: widget.businessId,
      businessName: widget.businessName,
      offer: offer,
    );
    _reload();
  }

  /// On the site, or put away as a draft: nothing is lost either way.
  Future<void> _setActive(Map<String, dynamic> o, bool on) async {
    final id = o['id'] as String;
    final fields = {'status': on ? 'active' : 'draft'};
    setState(() => _busy = id);
    await runAdminAction(context, () async {
      await updateRow('offers', id, fields);
      await recordAdminAction(
        action: 'update',
        table: 'offers',
        rowId: id,
        fields: fields,
        before: o,
        label: o['name'] as String?,
      );
      unawaited(refreshSite(businesses: [widget.businessId]));
    });
    if (mounted) setState(() => _busy = null);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final k = AdminKit.of(context);
    return AdminCard(
      title: tr('מבצעים', 'Deals'),
      subtitle: tr('מבצע פעיל מוצג בעמוד העסק ובכרטיסים שלו. כל שינוי כאן נשמר מיד.', 'An active deal shows on the business page and its cards. Changes here are saved at once.'),
      action: AdminButton.secondary(label: tr('מבצע חדש', 'New deal'), icon: Icons.add, onPressed: _edit),
      child: _Rows(
        rows: _rows,
        empty: tr('אין מבצעים לעסק הזה.', 'This business has no deals.'),
        onRetry: _reload,
        row: (o) {
          final status = o['status'] as String? ?? 'draft';
          final ended = status == 'active' && _past(o['end_at']);
          final from = _day(o['start_at']);
          final to = _day(o['end_at']);
          final (label, color) = switch (status) {
            // Still "active" in the table, but the site has dropped it.
            'active' when ended => (tr('הסתיים', 'Ended'), k.muted),
            'active' => (tr('פעיל', 'Active'), k.success),
            'expired' => (tr('פג תוקף', 'Expired'), k.muted),
            'redeemed_out' => (tr('אזל', 'Sold out'), k.muted),
            _ => (tr('טיוטה', 'Draft'), k.warning),
          };
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [Text(o['name'] as String? ?? '', style: k.label), AdminPill(label, color)],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (from.isNotEmpty) tr('מ־$from', 'From $from'),
                        to.isEmpty ? tr('ללא תאריך סיום', 'No end date') : tr('עד $to', 'Until $to'),
                      ].join(' · '),
                      style: k.hint,
                    ),
                  ],
                ),
              ),
              Switch(
                value: status == 'active',
                onChanged: _busy != null ? null : (v) => _setActive(o, v),
              ),
              const SizedBox(width: 8),
              AdminButton.secondary(label: tr('עריכה', 'Edit'), onPressed: () => _edit(o)),
            ],
          );
        },
      ),
    );
  }
}

// ─── Jobs ───

class BusinessJobsCard extends StatefulWidget {
  final String businessId;
  final String businessName;
  const BusinessJobsCard({super.key, required this.businessId, required this.businessName});

  @override
  State<BusinessJobsCard> createState() => _BusinessJobsCardState();
}

class _BusinessJobsCardState extends State<BusinessJobsCard> {
  late Future<List<Map<String, dynamic>>> _rows = _load();
  String? _busy;

  Future<List<Map<String, dynamic>>> _load() async => List<Map<String, dynamic>>.from(
        await SupabaseConfig.client
            .from('jobs')
            .select()
            .eq('business_id', widget.businessId)
            .order('created_at', ascending: false),
      );

  void _reload() {
    if (!mounted) return;
    // In braces: setState refuses a callback that hands back a Future.
    setState(() {
      // The card shows a failure itself; one that comes before it is drawn
      // again is not an unhandled error.
      _rows = _load()..ignore();
    });
  }

  Future<void> _edit([Map<String, dynamic>? job]) async {
    await AdminEditorPage.open<void>(
      context,
      _JobEditorPage(businessId: widget.businessId, businessName: widget.businessName, job: job),
    );
    _reload();
  }

  Future<void> _setStatus(Map<String, dynamic> j, String status) async {
    final id = j['id'] as String;
    final fields = <String, dynamic>{
      'status': status,
      // Reopened after its last day: without this it would stay hidden.
      if (status == 'active' && _past(j['expires_at'])) 'expires_at': null,
    };
    setState(() => _busy = id);
    await runAdminAction(context, () async {
      await updateRow('jobs', id, fields);
      await recordAdminAction(
        action: 'update',
        table: 'jobs',
        rowId: id,
        fields: fields,
        before: j,
        label: j['title'] as String?,
      );
      unawaited(refreshSite(businesses: [widget.businessId]));
    });
    if (mounted) setState(() => _busy = null);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final k = AdminKit.of(context);
    return AdminCard(
      title: tr('משרות', 'Jobs'),
      subtitle: tr('משרה פעילה מוצגת בעמוד העסק ובלוח המשרות. קידום, התראות ומספר המועמדויות — במדור "משרות".', 'An active job shows on the business page and the jobs board. Promotion, notifications and application counts are in the Jobs section.'),
      action: AdminButton.secondary(label: tr('משרה חדשה', 'New job'), icon: Icons.add, onPressed: _edit),
      child: _Rows(
        rows: _rows,
        empty: tr('אין משרות לעסק הזה.', 'This business has no jobs.'),
        onRetry: _reload,
        row: (j) {
          final status = j['status'] as String? ?? 'draft';
          final open = status == 'active' && !_past(j['expires_at']);
          final (label, color) = switch (status) {
            'active' when !open => (tr('פגה', 'Expired'), k.muted),
            'active' => (tr('פעילה', 'Active'), k.success),
            'expired' => (tr('פגה', 'Expired'), k.muted),
            'closed' => (tr('סגורה', 'Closed'), k.muted),
            _ => (tr('טיוטה', 'Draft'), k.warning),
          };
          final posted = _day(j['published_at']);
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [Text(j['title'] as String? ?? '', style: k.label), AdminPill(label, color)],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      posted.isEmpty ? tr('עוד לא פורסמה', 'Not posted yet') : tr('פורסמה $posted', 'Posted $posted'),
                      style: k.hint,
                    ),
                  ],
                ),
              ),
              // A draft is published from its form, where it can be read.
              if (status != 'draft') ...[
                AdminButton.secondary(
                  label: open ? tr('סגור משרה', 'Close job') : tr('פתח מחדש', 'Reopen'),
                  busy: _busy == j['id'],
                  onPressed: _busy != null ? null : () => _setStatus(j, open ? 'closed' : 'active'),
                ),
                const SizedBox(width: 8),
              ],
              AdminButton.secondary(label: tr('עריכה', 'Edit'), onPressed: () => _edit(j)),
            ],
          );
        },
      ),
    );
  }
}

/// A job's form, for the business it belongs to. The short one: what the app's
/// own form also has — salary, pictures, the youth and student lists — stays
/// as the owner set it there.
class _JobEditorPage extends StatefulWidget {
  final String businessId;
  final String businessName;
  final Map<String, dynamic>? job;
  const _JobEditorPage({required this.businessId, required this.businessName, this.job});

  @override
  State<_JobEditorPage> createState() => _JobEditorPageState();
}

class _JobEditorPageState extends State<_JobEditorPage> {
  static const _texts = [
    'title', 'description', 'requirements', 'scope', 'hours', 'location',
    'contact_name', 'contact_phone', 'contact_whatsapp', 'contact_email',
  ];

  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _c = {
    for (final t in _texts) t: TextEditingController(text: widget.job?[t] as String? ?? ''),
  };
  late final TextEditingController _expires;
  late String? _type = JobTypeX.parse(widget.job?['job_type'] as String?)?.value;
  late bool _byCall = widget.job?['apply_by_call'] == true;
  late bool _byWhatsapp = widget.job?['apply_by_whatsapp'] == true;
  late bool _byEmail = widget.job?['apply_by_email'] == true;
  // The table's own default: the app's form is on.
  late bool _byForm = widget.job?['apply_by_form'] as bool? ?? true;
  late bool _active = widget.job?['status'] == 'active';

  /// The form as it opened: only what differs from it is saved, so a change
  /// the owner made meanwhile in the app is not undone.
  late final Map<String, dynamic> _baseline;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final end = israelFromStored(widget.job?['expires_at'] as String?);
    _expires = TextEditingController(text: end == null ? '' : formatAdminDate(end));
    _baseline = _collect();
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    _expires.dispose();
    super.dispose();
  }

  static Map<String, String> get _types => {
    'full_time': tr('משרה מלאה', 'Full-time'),
    'part_time': tr('משרה חלקית', 'Part-time'),
    'shifts': tr('משמרות', 'Shifts'),
    'temporary': tr('זמנית', 'Temporary'),
    'freelance': tr('פרילנס', 'Freelance'),
    'internship': tr('התמחות', 'Internship'),
  };

  String _text(String key) => _c[key]!.text.trim();

  Map<String, dynamic> _collect() {
    final end = parseAdminDate(_expires.text);
    final was = widget.job?['status'] as String? ?? 'draft';
    return {
      for (final t in _texts) t: _text(t).isEmpty ? null : _text(t),
      'job_type': _type,
      'apply_by_call': _byCall,
      'apply_by_whatsapp': _byWhatsapp,
      'apply_by_email': _byEmail,
      'apply_by_form': _byForm,
      // Off closes a job that was up; one that was not keeps what it was.
      'status': _active ? 'active' : (was == 'active' ? 'closed' : was),
      // To the end of its last day.
      'expires_at': end == null ? null : israelToStored(DateTime(end.year, end.month, end.day, 23, 59)),
    };
  }

  /// What keeps the form from being saved, beyond a field's own check.
  String? get _problem {
    if (_byCall && _text('contact_phone').isEmpty) {
      return tr('כדי להגיש בטלפון צריך מספר טלפון.', 'Applying by phone needs a phone number.');
    }
    if (_byWhatsapp && _text('contact_whatsapp').isEmpty) {
      return tr('כדי להגיש ב־WhatsApp צריך מספר WhatsApp.', 'Applying by WhatsApp needs a WhatsApp number.');
    }
    if (_byEmail && _text('contact_email').isEmpty) {
      return tr('כדי להגיש במייל צריך כתובת מייל.', 'Applying by email needs an email address.');
    }
    if (_active && !(_byCall || _byWhatsapp || _byEmail || _byForm)) {
      return tr('יש לבחור לפחות דרך אחת להגשה.', 'Choose at least one way to apply.');
    }
    final end = parseAdminDate(_expires.text);
    if (_active && end != null && DateTime(end.year, end.month, end.day, 23, 59).isBefore(israelNow())) {
      return tr('היום האחרון כבר עבר: שנו אותו או כבו את המשרה.', 'The last day has passed: change it, or switch the job off.');
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_problem case final problem?) {
      setState(() => _error = problem);
      return;
    }
    final now = _collect();
    final job = widget.job;
    final fields = job == null
        ? now
        : {
            for (final e in now.entries)
              if (e.value != _baseline[e.key]) e.key: e.value,
          };
    if (fields.isEmpty) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      String? id = job?['id'] as String?;
      if (id == null) {
        final row = await SupabaseConfig.client
            .from('jobs')
            .insert({...fields, 'business_id': widget.businessId})
            .select('id')
            .single();
        id = row['id'] as String;
      } else {
        await expectWritten(SupabaseConfig.client.from('jobs').update(fields).eq('id', id).select('id'));
      }
      await recordAdminAction(
        action: job == null ? 'create' : 'update',
        table: 'jobs',
        rowId: id,
        fields: fields,
        before: job,
        label: _text('title'),
      );
      unawaited(refreshSite(businesses: [widget.businessId]));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = tr('השמירה נכשלה: $e', 'Saving failed: $e'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _long(String label, String key) {
    final k = AdminKit.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: k.label),
          const SizedBox(height: 6),
          TextFormField(controller: _c[key], minLines: 3, maxLines: null, style: k.body, decoration: k.input()),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final k = AdminKit.of(context);
    final neverPosted = widget.job?['published_at'] == null;
    return Form(
      key: _formKey,
      child: AdminEditorPage(
        title: widget.job == null ? tr('משרה חדשה', 'New job') : tr('עריכת משרה', 'Edit job'),
        onClose: () => Navigator.pop(context),
        actions: [
          AdminButton.secondary(label: tr('ביטול', 'Cancel'), onPressed: () => Navigator.pop(context)),
          AdminButton(
            label: tr('שמירה', 'Save'),
            icon: Icons.check,
            busy: _saving,
            onPressed: _saving ? null : _save,
          ),
        ],
        main: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(_error!, style: k.body.copyWith(color: AppColors.error)),
            ),
          AdminCard(
            title: tr('פרטי המשרה', 'Job details'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminField(
                  label: tr('תפקיד *', 'Title *'),
                  controller: _c['title']!,
                  validator: (v) => (v ?? '').trim().isEmpty ? tr('שדה חובה', 'Required field') : null,
                ),
                _long(tr('תיאור', 'Description'), 'description'),
                _long(tr('דרישות', 'Requirements'), 'requirements'),
                Text(tr('סוג המשרה', 'Job type'), style: k.label),
                const SizedBox(height: 6),
                DropdownButtonFormField<String?>(
                  initialValue: _type,
                  style: k.body,
                  decoration: k.input(),
                  items: [
                    DropdownMenuItem(value: null, child: Text(tr('לא צוין', 'Not stated'))),
                    for (final e in _types.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) => setState(() => _type = v),
                ),
                const SizedBox(height: 16),
                AdminField(
                  label: tr('היקף', 'Scope'),
                  controller: _c['scope']!,
                  hint: tr('למשל: 3 ימים בשבוע', 'e.g. 3 days a week'),
                ),
                AdminField(label: tr('שעות', 'Hours'), controller: _c['hours']!),
                AdminField(label: tr('מיקום', 'Location'), controller: _c['location']!),
              ],
            ),
          ),
          AdminCard(
            title: tr('איך מגישים', 'How to apply'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminField(label: tr('איש קשר', 'Contact person'), controller: _c['contact_name']!),
                AdminField(
                  label: tr('טלפון', 'Phone'),
                  controller: _c['contact_phone']!,
                  textDirection: TextDirection.ltr,
                  keyboardType: TextInputType.phone,
                ),
                AdminSwitchRow(label: tr('הגשה בטלפון', 'Apply by phone'), value: _byCall, onChanged: (v) => setState(() => _byCall = v)),
                const SizedBox(height: 12),
                AdminField(
                  label: 'WhatsApp',
                  controller: _c['contact_whatsapp']!,
                  textDirection: TextDirection.ltr,
                  keyboardType: TextInputType.phone,
                ),
                AdminSwitchRow(label: tr('הגשה ב־WhatsApp', 'Apply by WhatsApp'), value: _byWhatsapp, onChanged: (v) => setState(() => _byWhatsapp = v)),
                const SizedBox(height: 12),
                AdminField(
                  label: tr('מייל', 'Email'),
                  controller: _c['contact_email']!,
                  textDirection: TextDirection.ltr,
                  keyboardType: TextInputType.emailAddress,
                ),
                AdminSwitchRow(label: tr('הגשה במייל', 'Apply by email'), value: _byEmail, onChanged: (v) => setState(() => _byEmail = v)),
                const SizedBox(height: 12),
                AdminSwitchRow(
                  label: tr('טופס באפליקציה', 'Form in the app'),
                  description: tr('המועמדויות מגיעות לבעל העסק באפליקציה.', 'Applications reach the business owner in the app.'),
                  value: _byForm,
                  onChanged: (v) => setState(() => _byForm = v),
                ),
              ],
            ),
          ),
        ],
        side: [
          AdminCard(
            title: tr('פרסום', 'Publishing'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminSwitchRow(
                  label: tr('משרה פעילה', 'Active job'),
                  // The database sends it (00069), the first time only.
                  description: neverPosted
                      ? tr('עם הפרסום הראשון נשלחת התראה למי שהפעיל "משרות" באפליקציה.', 'The first time it goes up, everyone who turned on Jobs in the app is notified.')
                      : null,
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                ),
                const SizedBox(height: 16),
                Text(tr('יום אחרון (לא חובה)', 'Last day (optional)'), style: k.label),
                const SizedBox(height: 6),
                AdminDateField(controller: _expires, decoration: k.input()),
              ],
            ),
          ),
          AdminCard(title: tr('עסק', 'Business'), child: Text(widget.businessName, style: k.body)),
        ],
      ),
    );
  }
}
