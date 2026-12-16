import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/time/israel_time.dart';
import '../../../core/theme/app_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show FunctionException, PostgrestException, StorageException;
import '../../../core/supabase/supabase_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/network_photo.dart';
import '../ui/admin_kit.dart';
import '../providers/admin_businesses_provider.dart';
import '../providers/site_refresh.dart';
import '../widgets/admin_form_pickers.dart';
import '../widgets/business_stats_dialog.dart';
import '../widgets/admin_gallery_editor.dart';
import '../widgets/business_deals_jobs.dart';
import '../widgets/admin_load_error.dart';
import '../widgets/seo_preview.dart';
import '../widgets/image_upload_field.dart';
import '../admin_language.dart';
import 'admin_restaurants_page_settings.dart';

class AdminBusinessesScreen extends ConsumerStatefulWidget {
  const AdminBusinessesScreen({super.key});

  @override
  ConsumerState<AdminBusinessesScreen> createState() =>
      _AdminBusinessesScreenState();
}

class _AdminBusinessesScreenState extends ConsumerState<AdminBusinessesScreen> {
  String _statusFilter = '';
  final _searchController = TextEditingController();
  final _debouncer = _Debouncer(milliseconds: 400);

  @override
  void dispose() {
    _debouncer.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final businessesAsync = ref.watch(adminBusinessListProvider);
    final isWide = MediaQuery.of(context).size.width > 900;

    return Column(
      children: [
        AdminListToolbar(
          search: AdminSearchField(
            controller: _searchController,
            width: isWide ? 320 : 200,
            hint: tr('חיפוש עסק...', 'Search businesses...'),
            onChanged: (v) => _debouncer.run(() {
              ref
                  .read(adminBusinessListProvider.notifier)
                  .setSearch(v.isEmpty ? null : v);
            }),
          ),
          filters: [
            AdminFilterChip(tr('הכל', 'All'), _statusFilter.isEmpty, () {
              setState(() => _statusFilter = '');
              ref
                  .read(adminBusinessListProvider.notifier)
                  .setStatusFilter(null);
            }),
            AdminFilterChip(tr('פעיל', 'Active'), _statusFilter == 'active', () {
              setState(() => _statusFilter = 'active');
              ref
                  .read(adminBusinessListProvider.notifier)
                  .setStatusFilter('active');
            }),
            AdminFilterChip(tr('ממתין', 'Pending'), _statusFilter == 'pending', () {
              setState(() => _statusFilter = 'pending');
              ref
                  .read(adminBusinessListProvider.notifier)
                  .setStatusFilter('pending');
            }),
            AdminFilterChip(tr('מושהה', 'Paused'), _statusFilter == 'suspended', () {
              setState(() => _statusFilter = 'suspended');
              ref
                  .read(adminBusinessListProvider.notifier)
                  .setStatusFilter('suspended');
            }),
            // Where a closed business is found again to be reopened.
            AdminFilterChip(tr('סגור', 'Closed'), _statusFilter == 'closed', () {
              setState(() => _statusFilter = 'closed');
              ref
                  .read(adminBusinessListProvider.notifier)
                  .setStatusFilter('closed');
            }),
          ],
          // `valueOrNull`: `whenData(...).value` throws when the list
          // failed to load, and greyed the whole section until a reload.
          count: switch (businessesAsync.valueOrNull) {
            final list? => tr('${list.length} עסקים', '${list.length} businesses'),
            null => null,
          },
          actions: [
            AdminToolbarButton(
              label: tr('עמוד המסעדות', 'Restaurants page'),
              icon: Icons.restaurant_outlined,
              primary: false,
              onPressed: () => AdminEditorPage.open<void>(context, const AdminRestaurantsPageSettings()),
            ),
            const SizedBox(width: 8),
            AdminToolbarButton(
              label: tr('עסק חדש', 'New business'),
              onPressed: () => _showBusinessEditor(context, ref),
            ),
          ],
        ),

        // ─── Table ───
        Expanded(
          child: businessesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 48,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('שגיאה בטעינת עסקים', 'Error loading businesses'),
                    style: TextStyle(
                      fontFamily: AppFonts.rubik,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$e',
                    style: TextStyle(
                      fontFamily: AppFonts.rubik,
                      fontSize: 12,
                      color: AppColors.grayText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () =>
                        ref.read(adminBusinessListProvider.notifier).load(),
                    child: Text(tr('נסה שוב', 'Try again')),
                  ),
                ],
              ),
            ),
            data: (businesses) {
              if (businesses.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.store_outlined,
                        size: 48,
                        color: AppColors.grayLight.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        tr('אין עסקים', 'No businesses'),
                        style: TextStyle(
                          fontFamily: AppFonts.rubik,
                          color: AppColors.grayText,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return _BusinessTable(
                businesses: businesses,
                categoryNames:
                    ref.watch(adminBusinessCategoryNamesProvider).valueOrNull ??
                    const {},
                isWide: isWide,
                onTap: (biz) =>
                    _showBusinessEditor(context, ref, business: biz),
                onAction: (action, biz) => _handleAction(action, biz),
              );
            },
          ),
        ),
      ],
    );
  }

  /// The business's owner by e-mail (O4): the owner-invite function invites
  /// an address with no account (Supabase's invitation e-mail, whose link
  /// lets them choose a password) or links an existing one, and makes it the
  /// business's owner. A business with another owner asks before replacing.
  Future<void> _inviteOwner(Map<String, dynamic> biz, {bool replace = false, String? email, String? name}) async {
    final emailCtl = TextEditingController(text: email ?? '');
    final nameCtl = TextEditingController(text: name ?? '');
    if (!replace) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr('הזמנת בעלים במייל', 'Invite the owner by e-mail'), style: TextStyle(fontFamily: AppFonts.rubik, fontWeight: FontWeight.w700)),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr('בעלי "${biz['name']}" יקבלו מייל לבחירת סיסמה ויוכלו לנהל את העסק מהאפליקציה. מי שכבר יש לו חשבון יוגדר כבעלים בלי מייל.',
                      'The owner of "${biz['name']}" gets an e-mail to choose a password and can then manage the business in the app. Someone who already has an account is made the owner without an e-mail.'),
                  style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13, color: AppColors.grayText),
                ),
                const SizedBox(height: 14),
                TextField(controller: emailCtl, keyboardType: TextInputType.emailAddress, textDirection: TextDirection.ltr,
                    decoration: InputDecoration(labelText: tr('אימייל', 'E-mail'))),
                const SizedBox(height: 10),
                TextField(controller: nameCtl, decoration: InputDecoration(labelText: tr('שם (לא חובה)', 'Name (optional)'))),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('ביטול', 'Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('שליחה', 'Send'))),
          ],
        ),
      );
      if (go != true || !mounted) return;
    }
    final address = emailCtl.text.trim();
    final who = nameCtl.text.trim();
    Map<String, dynamic>? result;
    int status = 200;
    try {
      final res = await SupabaseConfig.client.functions.invoke('owner-invite', body: {
        'business_id': biz['id'],
        'email': address,
        if (who.isNotEmpty) 'full_name': who,
        if (replace) 'replace': true,
      });
      result = (res.data as Map?)?.cast<String, dynamic>();
    } on FunctionException catch (e) {
      status = e.status;
      result = (e.details is Map) ? (e.details as Map).cast<String, dynamic>() : {'error': '${e.details}'};
    } catch (e) {
      status = 0;
      result = {'error': '$e'};
    }
    if (!mounted) return;
    final error = result?['error'] as String?;
    if (status == 409 && error == 'business-has-owner') {
      final swap = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(tr('לעסק כבר יש בעלים. להחליף אותו ב-$address?', 'The business already has an owner. Replace them with $address?'),
              style: TextStyle(fontFamily: AppFonts.rubik)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('ביטול', 'Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('החלפה', 'Replace'))),
          ],
        ),
      );
      if (swap == true && mounted) await _inviteOwner(biz, replace: true, email: address, name: who);
      return;
    }
    final message = switch ((status, error)) {
      (200, _) when result?['invited'] == true => tr('נשלחה הזמנה ל-$address, והוא/היא מוגדר/ת כבעלי העסק.', 'An invitation went to $address, now set as the owner.'),
      (200, _) => tr('$address כבר רשום/ה באפליקציה והוגדר/ה כבעלי העסק.', '$address already has an account and is now the owner.'),
      (_, 'bad-input') => tr('כתובת המייל אינה תקינה.', 'That e-mail address is not valid.'),
      (_, 'not-allowed') => tr('אין לכם הרשאה לערוך עסקים.', 'You may not edit businesses.'),
      _ => tr('ההזמנה לא נשלחה: ${error ?? status}', 'The invitation was not sent: ${error ?? status}'),
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    if (status == 200) ref.invalidate(adminBusinessListProvider);
  }

  /// Row actions wait for the write and say so when it is refused; they
  /// used to fire and forget, so a failure left the row as it was with no
  /// word why.
  Future<void> _handleAction(String action, Map<String, dynamic> biz) async {
    final notifier = ref.read(adminBusinessListProvider.notifier);
    final id = biz['id'] as String;
    switch (action) {
      case 'edit':
        _showBusinessEditor(context, ref, business: biz);
      case 'stats':
        showBusinessStats(context, id, biz['name'] as String? ?? '');
      case 'invite_owner':
        await _inviteOwner(biz);
      case 'activate':
        await runAdminAction(
          context,
          () => notifier.updateStatus(id, 'active'),
        );
      case 'suspend':
        await runAdminAction(
          context,
          () => notifier.updateStatus(id, 'suspended'),
        );
      case 'delete':
        final close = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              tr('סגירת עסק', 'Close business'),
              style: TextStyle(
                fontFamily: AppFonts.rubik,
                fontWeight: FontWeight.w700,
              ),
            ),
            content: Text(
              tr('לסמן את "${biz['name']}" כסגור? העסק ירד מהאפליקציה '
              'וניתן יהיה להחזירו על ידי שינוי הסטטוס.', 'Mark "${biz['name']}" as closed? The business will leave the app, and it can be brought back by changing its status.'),
              style: TextStyle(fontFamily: AppFonts.rubik),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(
                  tr('ביטול', 'Cancel'),
                  style: TextStyle(fontFamily: AppFonts.rubik),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  tr('סמן כסגור', 'Mark as closed'),
                  style: TextStyle(
                    fontFamily: AppFonts.rubik,
                    color: AppColors.error,
                  ),
                ),
              ),
            ],
          ),
        );
        if (close == true && mounted) {
          await runAdminAction(context, () => notifier.deleteBusiness(id));
        }
    }
  }

  void _showBusinessEditor(
    BuildContext context,
    WidgetRef ref, {
    Map<String, dynamic>? business,
  }) {
    // A page of its own rather than a small dialog (7 Oct).
    AdminEditorPage.open<void>(context, _BusinessEditorDialog(business: business));
  }
}

// ─── Business Table ───

class _BusinessTable extends StatelessWidget {
  final List<Map<String, dynamic>> businesses;

  /// Business id → its categories as the list shows them.
  final Map<String, List<String>> categoryNames;
  final bool isWide;
  final void Function(Map<String, dynamic>) onTap;
  final void Function(String action, Map<String, dynamic>) onAction;

  const _BusinessTable({
    required this.businesses,
    required this.categoryNames,
    required this.isWide,
    required this.onTap,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header — CRM-style table header
        AdminTableHeader(
          children: [
            _Col(tr('עסק', 'Business'), flex: 3),
            if (isWide) _Col(tr('קטגוריה', 'Category'), flex: 2),
            _Col(tr('שכונה', 'Neighbourhood'), flex: 2),
            _Col(tr('סטטוס', 'Status'), flex: 1),
            if (isWide) _Col(tr('דירוג', 'Rating'), flex: 1),
            if (isWide) _Col(tr('ביקורות', 'Reviews'), flex: 1),
            const SizedBox(width: 40),
          ],
        ),

        // Rows
        Expanded(
          child: ListView.builder(
            itemCount: businesses.length,
            itemBuilder: (_, i) {
              final biz = businesses[i];
              final status = biz['status'] as String? ?? 'draft';
              final neighborhood =
                  biz['neighborhoods'] as Map<String, dynamic>?;
              final rating = (biz['rating'] as num?)?.toDouble() ?? 0;
              final reviewCount = biz['review_count'] as int? ?? 0;

              return AdminTableRow(
                onTap: () => onTap(biz),
                child: Row(
                  children: [
                    // Logo + Name. The slot is kept when there is no
                    // logo, so the columns after it stay aligned.
                    if (biz['logo_url'] == null)
                      const SizedBox(width: 48)
                    else ...[
                      // A small copy at the size it is drawn, not the full
                      // upload (6 Nov) — see NetworkPhoto.
                      NetworkPhoto(
                        url: biz['logo_url'] as String,
                        width: 38,
                        height: 38,
                        radius: BorderRadius.circular(6),
                        gradient: const [AppColors.surfaceLight, AppColors.surfaceLight],
                        icon: Icons.store,
                        iconSize: 18,
                        iconColor: AppColors.grayLight,
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  biz['name'] as String? ?? '',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: AppFonts.rubik,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                              // Parks share this list; the badge tells
                              // them apart at a glance.
                              if (biz['kind'] == 'park') ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE6F4EA),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    tr('פארק', 'Park'),
                                    style: TextStyle(
                                      fontFamily: AppFonts.rubik,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF1E7B34),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Text(
                            biz['slug'] as String? ?? '',
                            style: TextStyle(
                              fontFamily: AppFonts.rubik,
                              fontSize: 11,
                              color: AppColors.grayLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Its categories, from entity_categories. A dash where
                    // there are none: such a business is in no category
                    // list on the site, which is worth seeing here.
                    if (isWide)
                      Expanded(
                        flex: 2,
                        child: Text(
                          (categoryNames[biz['id']] ?? const []).isEmpty
                              ? '—'
                              : categoryNames[biz['id']]!.join(', '),
                          style: TextStyle(
                            fontFamily: AppFonts.rubik,
                            fontSize: 12,
                            color: AppColors.grayText,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    // Neighborhood
                    Expanded(
                      flex: 2,
                      child: Text(
                        neighborhood?['name'] as String? ?? '—',
                        style: TextStyle(
                          fontFamily: AppFonts.rubik,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    // Status
                    Expanded(flex: 1, child: _StatusPill(status)),
                    // Rating
                    if (isWide)
                      Expanded(
                        flex: 1,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (rating > 0) ...[
                              Icon(
                                Icons.star,
                                size: 14,
                                color: rating >= 4
                                    ? AppColors.gold
                                    : AppColors.grayLight,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                rating.toStringAsFixed(1),
                                style: TextStyle(
                                  fontFamily: AppFonts.rubik,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ] else
                              Text(
                                '—',
                                style: TextStyle(
                                  fontFamily: AppFonts.rubik,
                                  fontSize: 13,
                                  color: AppColors.grayLight,
                                ),
                              ),
                          ],
                        ),
                      ),
                    // Reviews
                    if (isWide)
                      Expanded(
                        flex: 1,
                        child: Text(
                          '$reviewCount',
                          style: TextStyle(
                            fontFamily: AppFonts.rubik,
                            fontSize: 13,
                            color: AppColors.grayText,
                          ),
                        ),
                      ),
                    // Actions
                    PopupMenuButton<String>(
                      icon: const Icon(
                        Icons.more_vert,
                        size: 18,
                        color: AppColors.grayLight,
                      ),
                      onSelected: (v) => onAction(v, biz),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(
                            tr('עריכה', 'Edit'),
                            style: TextStyle(
                              fontFamily: AppFonts.rubik,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'invite_owner',
                          child: Text(
                            tr('הזמנת בעלים במייל', 'Invite owner by e-mail'),
                            style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
                          ),
                        ),
                        // Views and clicks on the business's page (00048).
                        PopupMenuItem(
                          value: 'stats',
                          child: Text(
                            tr('סטטיסטיקות', 'Statistics'),
                            style: TextStyle(
                              fontFamily: AppFonts.rubik,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        if (status != 'active')
                          PopupMenuItem(
                            value: 'activate',
                            child: Text(
                              status == 'closed' ? tr('פתיחה מחדש', 'Reopen') : tr('אשר', 'Confirm'),
                              style: TextStyle(
                                fontFamily: AppFonts.rubik,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        if (status != 'suspended')
                          PopupMenuItem(
                            value: 'suspend',
                            child: Text(
                              tr('השהה', 'Pause'),
                              style: TextStyle(
                                fontFamily: AppFonts.rubik,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        if (status != 'closed')
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              tr('סגירת העסק', 'Closing the business'),
                              style: TextStyle(
                                fontFamily: AppFonts.rubik,
                                fontSize: 13,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Col extends StatelessWidget {
  final String label;
  final int flex;
  const _Col(this.label, {this.flex = 1});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        label,
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill(this.status);

  @override
  Widget build(BuildContext context) {
    final k = AdminKit.of(context);
    final (label, color) = switch (status) {
      'active' => (tr('פעיל', 'Active'), k.success),
      'pending' => (tr('ממתין', 'Pending'), k.warning),
      'suspended' => (tr('מושהה', 'Paused'), k.danger),
      'closed' => (tr('סגור', 'Closed'), k.muted),
      'draft' => (tr('טיוטה', 'Draft'), k.muted),
      _ => (status, k.muted),
    };
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: AdminPill(label, color),
    );
  }
}

// ─── Business Editor Dialog ───

class _BusinessEditorDialog extends ConsumerStatefulWidget {
  final Map<String, dynamic>? business;
  const _BusinessEditorDialog({this.business});

  @override
  ConsumerState<_BusinessEditorDialog> createState() =>
      _BusinessEditorDialogState();
}

class _BusinessEditorDialogState extends ConsumerState<_BusinessEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  // Images
  late final TextEditingController _logoUrl;
  late final TextEditingController _coverUrl;
  late final TextEditingController _ogImageUrl;
  // Basic info
  late final TextEditingController _name;
  late final TextEditingController _nameEn;

  /// Whether the database has `name_en` yet; until 00062 runs the field is
  /// neither shown nor saved, so a save cannot fail on it.
  bool get _hasNameEn =>
      widget.business?.containsKey('name_en') ??
      (ref.read(adminBusinessListProvider).valueOrNull?.firstOrNull
              ?.containsKey('name_en') ??
          false);
  late final TextEditingController _slug;

  /// Opening hours as the business writes them (00071) — what the old site
  /// had, holiday notes and all. The pages show it where no day below has
  /// hours. Like `name_en`, neither shown nor saved until the column exists.
  late final TextEditingController _hoursText;
  bool get _hasHoursText =>
      widget.business?.containsKey('hours_text') ??
      (ref.read(adminBusinessListProvider).valueOrNull?.firstOrNull
              ?.containsKey('hours_text') ??
          false);

  /// The business's place on Google Maps (00073), whose hours the pages show
  /// when there are none here. Shown and saved once the column exists.
  late final TextEditingController _googlePlaceId;
  bool get _hasGooglePlace =>
      widget.business?.containsKey('google_place_id') ??
      (ref.read(adminBusinessListProvider).valueOrNull?.firstOrNull
              ?.containsKey('google_place_id') ??
          false);
  late final TextEditingController _shortDesc;
  late final TextEditingController _fullDesc;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _website;
  late final TextEditingController _whatsapp;
  late final TextEditingController _instagram;

  // The buttons on the business's page on the site (the client's spec, 15
  // Dec): each shows only while its address is filled in.
  late final TextEditingController _orderUrl;
  late final TextEditingController _menuUrl;
  late final TextEditingController _reserveUrl;
  late final TextEditingController _wazeUrl;
  late final TextEditingController _googleMapsUrl;
  late final TextEditingController _address;
  late final TextEditingController _lat;
  late final TextEditingController _lng;

  // SEO
  late final TextEditingController _metaTitle;
  late final TextEditingController _metaDesc;
  late final TextEditingController _metaKeywords;
  late final TextEditingController _ogTitle;
  late final TextEditingController _ogDesc;
  late final TextEditingController _canonical;

  // The homepage's recommended strip shows a featured business only inside
  // this window; empty means no limit on that side.
  late final TextEditingController _featuredStart;
  late final TextEditingController _featuredEnd;

  /// The photos under the business page's Photos tab.
  final _gallery = AdminGalleryController(
    entityType: 'business',
    folder: 'businesses/gallery',
  );

  /// Set once a new business has been inserted. If something after the
  /// insert fails — hours, a photo — saving again updates that row instead
  /// of inserting a second copy.
  String? _createdId;

  /// Why the last save failed, shown in the dialog itself. A snackbar opens
  /// on the page behind the dialog, under its barrier, where it is easy to
  /// miss.
  String? _error;

  String _status = 'draft';

  /// 'business' or 'park'. A park is shown on the Municipal page's Parks
  /// tile, not in the directory, and its page has no phone, website or menu.
  String _kind = 'business';
  String? _neighborhoodId;
  String _kosher = 'none';
  String? _priceLevel;
  bool _hasDelivery = false;
  bool _hasOutdoor = false;
  bool _isAccessible = false;
  bool _hasTakeaway = false;
  bool _hasParking = false;
  bool _petFriendly = false;
  bool _kidFriendly = false;
  bool _hasWifi = false;
  bool _openOnShabbat = false;
  bool _isFeatured = false;
  bool _isRecommended = false;
  bool _isVerified = false;
  bool _noindex = false;
  /// "Send a notification when it goes live" (`notify_on_publish`,
  /// migration 00045). On for a new row; a row from before notifications
  /// existed opens with it off. Ticking it on a row that is already live and
  /// was never announced sends one; clearing it before the notification
  /// goes out cancels it.
  bool _notifyOnPublish = true;

  bool get _isEditing => widget.business != null;

  /// The row being edited, or the one this dialog has just created.
  String? get _rowId => widget.business?['id'] as String? ?? _createdId;

  /// The menu lines being edited. Loaded once when the editor opens on an
  /// existing business; a new business starts with none.
  final List<Map<String, dynamic>> _menuItems = [];
  bool _menuLoaded = false;
  int _nextMenuKey = 0;

  Widget _buildMenuTab() {
    // A new business has no menu to load, so it starts empty and is saved
    // with the rest once the row exists.
    if (!_isEditing) return _menuList();

    final id = widget.business!['id'] as String;
    final async = ref.watch(adminMenuItemsProvider(id));

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text('$e', style: TextStyle(fontFamily: AppFonts.rubik)),
      ),
      data: (rows) {
        if (!_menuLoaded) {
          _menuItems
            ..clear()
            ..addAll(
              rows.map(
                (r) => {
                  // The id goes with the line, so a save updates this row
                  // instead of replacing the whole menu.
                  'id': r['id'],
                  '_key': _nextMenuKey++,
                  'section': r['section'],
                  'name': r['name'],
                  'description': r['description'],
                  'price_agorot': r['price_agorot'],
                  'is_available': r['is_available'] ?? true,
                },
              ),
            );
          _menuLoaded = true;
        }
        return _menuList();
      },
    );
  }

  Widget _menuList() {
    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        Text(
          tr('כל שורה היא פריט. \u05f4קטגוריה\u05f4 היא הכותרת שמעליו — למשל \u05f4ראשונות\u05f4.', 'Each line is an item. "Category" is the heading above it — for example "Starters".'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 12,
            color: AppColors.grayText,
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < _menuItems.length; i++)
          _MenuItemRow(
            // Keyed by the line, not its place: keyed by index, removing a
            // line left the fields below it showing the text of the one
            // before.
            key: ValueKey(_menuItems[i]['_key']),
            item: _menuItems[i],
            onChanged: (v) => setState(() => _menuItems[i] = v),
            onRemove: () => setState(() => _menuItems.removeAt(i)),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => setState(
            () => _menuItems.add({
              '_key': _nextMenuKey++,
              'section': null,
              'name': '',
              'description': null,
              'price_agorot': null,
              'is_available': true,
            }),
          ),
          icon: const Icon(Icons.add, size: 18),
          label: Text(
            tr('הוספת פריט', 'Add item'),
            style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
          ),
        ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    for (var d = DateTime.monday; d <= DateTime.sunday; d++) {
      _openCtl[d] = TextEditingController();
      _closeCtl[d] = TextEditingController();
      _dayClosed[d] = false;
    }
    if (_isEditing) {
      _loadHours();
      _loadCategories();
      _gallery.load(widget.business!['id'] as String);
    } else {
      _menuLoaded = true;
    }
    final b = widget.business;

    _logoUrl = TextEditingController(text: b?['logo_url'] as String? ?? '');
    // `cover_url` is the column. This read `cover_image_url`, which does
    // not exist, so every cover showed as empty and every save was refused.
    _coverUrl = TextEditingController(text: b?['cover_url'] as String? ?? '');
    _ogImageUrl = TextEditingController(
      text: b?['og_image_url'] as String? ?? '',
    );
    _name = TextEditingController(text: b?['name'] as String? ?? '');
    _nameEn = TextEditingController(text: b?['name_en'] as String? ?? '');
    _slug = TextEditingController(text: b?['slug'] as String? ?? '');
    _hoursText = TextEditingController(text: b?['hours_text'] as String? ?? '');
    _googlePlaceId = TextEditingController(text: b?['google_place_id'] as String? ?? '');
    _shortDesc = TextEditingController(
      text: b?['short_description'] as String? ?? '',
    );
    _fullDesc = TextEditingController(
      text: b?['full_description'] as String? ?? '',
    );
    _phone = TextEditingController(text: b?['phone'] as String? ?? '');
    _email = TextEditingController(text: b?['email'] as String? ?? '');
    _website = TextEditingController(text: b?['website'] as String? ?? '');
    _whatsapp = TextEditingController(text: b?['whatsapp'] as String? ?? '');
    _instagram = TextEditingController(text: b?['instagram'] as String? ?? '');
    _orderUrl = TextEditingController(text: b?['cta_order_url'] as String? ?? '');
    _menuUrl = TextEditingController(text: b?['cta_menu_url'] as String? ?? '');
    _reserveUrl = TextEditingController(text: b?['cta_reserve_url'] as String? ?? '');
    _wazeUrl = TextEditingController(text: b?['waze_url'] as String? ?? '');
    _googleMapsUrl = TextEditingController(text: b?['google_maps_url'] as String? ?? '');
    _address = TextEditingController(text: b?['address'] as String? ?? '');
    _lat = TextEditingController(
      text: (b?['latitude'] as num?)?.toString() ?? '',
    );
    _lng = TextEditingController(
      text: (b?['longitude'] as num?)?.toString() ?? '',
    );
    _metaTitle = TextEditingController(text: b?['meta_title'] as String? ?? '');
    _metaDesc = TextEditingController(
      text: b?['meta_description'] as String? ?? '',
    );
    _metaKeywords = TextEditingController(
      text: b?['meta_keywords'] as String? ?? '',
    );
    _ogTitle = TextEditingController(text: b?['og_title'] as String? ?? '');
    _ogDesc = TextEditingController(
      text: b?['og_description'] as String? ?? '',
    );
    _canonical = TextEditingController(text: b?['canonical_url'] as String? ?? '');
    _featuredStart = TextEditingController(
      text: _dateText(b?['featured_start'] as String?),
    );
    _featuredEnd = TextEditingController(
      text: _dateText(b?['featured_end'] as String?),
    );

    _status = b?['status'] as String? ?? 'draft';
    _kind = b?['kind'] as String? ?? 'business';
    _neighborhoodId = b?['neighborhood_id'] as String?;
    _kosher = b?['kosher_level'] as String? ?? 'none';
    _priceLevel = b?['price_level'] as String?;
    _hasDelivery = b?['has_delivery'] as bool? ?? false;
    _hasOutdoor = b?['has_outdoor'] as bool? ?? false;
    _isAccessible = b?['is_accessible'] as bool? ?? false;
    _hasTakeaway = b?['has_takeaway'] as bool? ?? false;
    _hasParking = b?['has_parking'] as bool? ?? false;
    _petFriendly = b?['pet_friendly'] as bool? ?? false;
    _kidFriendly = b?['kid_friendly'] as bool? ?? false;
    _hasWifi = b?['has_wifi'] as bool? ?? false;
    _openOnShabbat = b?['open_on_shabbat'] as bool? ?? false;
    _isFeatured = b?['is_featured'] as bool? ?? false;
    _isRecommended = b?['is_recommended'] as bool? ?? false;
    _isVerified = b?['is_verified'] as bool? ?? false;
    _notifyOnPublish = b == null || (b['notify_on_publish'] as bool? ?? false);
    _noindex = b?['noindex'] as bool? ?? false;
  }

  @override
  void dispose() {
    for (final c in _openCtl.values) {
      c.dispose();
    }
    for (final c in _closeCtl.values) {
      c.dispose();
    }
    _bulkOpen.dispose();
    _bulkClose.dispose();
    _logoUrl.dispose();
    _coverUrl.dispose();
    _ogImageUrl.dispose();
    for (final c in _placeCtl.values) {
      c.dispose();
    }
    _featuredStart.dispose();
    _featuredEnd.dispose();
    _gallery.dispose();
    _name.dispose();
    _nameEn.dispose();
    _slug.dispose();
    _hoursText.dispose();
    _googlePlaceId.dispose();
    _shortDesc.dispose();
    _fullDesc.dispose();
    _phone.dispose();
    _email.dispose();
    _website.dispose();
    _whatsapp.dispose();
    _instagram.dispose();
    _orderUrl.dispose();
    _menuUrl.dispose();
    _reserveUrl.dispose();
    _wazeUrl.dispose();
    _googleMapsUrl.dispose();
    _address.dispose();
    _lat.dispose();
    _lng.dispose();
    _metaTitle.dispose();
    _metaDesc.dispose();
    _metaKeywords.dispose();
    _ogTitle.dispose();
    _ogDesc.dispose();
    _canonical.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final neighborhoods = ref.watch(neighborhoodsProvider);
    final k = AdminKit.of(context);

    // One page, every part of the business in view — it was a dialog with
    // six tabs, and a field on another tab could not even be checked.
    return Form(
      key: _formKey,
      child: AdminEditorPage(
        title: _isEditing ? tr('עריכת עסק', 'Edit business') : tr('עסק חדש', 'New business'),
        status: _isEditing ? _StatusPill(_status) : null,
        onClose: () => Navigator.pop(context),
        actions: [
          AdminButton(
            label: _isEditing ? tr('שמירה', 'Save') : tr('יצירת עסק', 'Create business'),
            icon: Icons.check,
            busy: _saving,
            onPressed: _saving ? null : _save,
          ),
        ],
        main: [
          if (_error != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: k.danger.withValues(alpha: 0.06),
                border: Border.all(color: k.danger.withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(k.radius),
              ),
              child: Text(_error!, style: k.body.copyWith(color: k.danger)),
            ),
          AdminCard(title: tr('פרטי העסק', 'Business details'), child: _buildDetailsTab(neighborhoods)),
          // The gallery editor has its own heading.
          AdminCard(child: AdminGalleryEditor(controller: _gallery)),
          AdminCard(
            title: tr('שעות פתיחה', 'Opening hours'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_hasHoursText) ...[
                  TextFormField(
                    controller: _hoursText,
                    minLines: 3,
                    maxLines: 8,
                    style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
                    decoration: InputDecoration(
                      labelText: tr('שעות פתיחה (טקסט)', 'Opening hours (text)'),
                      labelStyle: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
                      helperText: tr(
                        'מוצג בדף העסק כשלא הוגדרו שעות לפי יום',
                        'Shown on the business page when no hours are set day by day',
                      ),
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                if (_hasGooglePlace) ...[
                  TextFormField(
                    controller: _googlePlaceId,
                    style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
                    decoration: InputDecoration(
                      labelText: tr('מזהה המקום ב-Google Maps', 'Google Maps place ID'),
                      labelStyle: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
                      helperText: tr(
                        'כשאין כאן שעות, דף העסק מציג את השעות מ-Google. ריק — ללא',
                        'When there are no hours here, the page shows Google\'s. Empty for none',
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                _buildHoursTab(),
              ],
            ),
          ),
          AdminCard(title: tr('תפריט', 'Menu'), collapsible: true, initiallyOpen: _menuItems.isNotEmpty, child: _buildMenuTab()),
          // Each is a row of its own, written as it is changed rather than
          // with this page's Save — so only once the business exists.
          if (_rowId case final id? when _kind == 'business') ...[
            BusinessDealsCard(businessId: id, businessName: _name.text.trim()),
            BusinessJobsCard(businessId: id, businessName: _name.text.trim()),
          ],
        ],
        side: [
          AdminCard(title: tr('מאפיינים וקידום', 'Features and promotion'), child: _buildAttributesTab()),
          AdminCard(
            title: 'SEO',
            subtitle: tr('כתובת, תיאור לגוגל ולשיתוף', 'Address, description for Google and sharing'),
            collapsible: true,
            initiallyOpen: false,
            child: _buildSeoTab(),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsTab(
    AsyncValue<List<Map<String, dynamic>>> neighborhoods,
  ) {
    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        Text(
          tr('סוג', 'Type'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(value: 'business', label: Text(tr('עסק', 'Business'))),
            ButtonSegment(value: 'park', label: Text(tr('פארק', 'Park'))),
          ],
          selected: {_kind},
          onSelectionChanged: (v) => setState(() => _kind = v.first),
        ),
        if (_kind == 'park') ...[
          const SizedBox(height: 6),
          Text(
            tr('פארק מוצג בעמוד העירייה ← פארקים, ולא במדריך העסקים. בדף הפארק '
            'אין טלפון, אתר או תפריט; נשמרים תיאור, תמונות, ביקורות ומיקום.', 'A park is shown on the Municipal page → Parks, not in the business directory. A park page has no phone, website or menu; description, photos, reviews and location are kept.'),
            style: TextStyle(
              fontFamily: AppFonts.rubik,
              fontSize: 12,
              color: AppColors.adminTextLight,
            ),
          ),
        ],
        const SizedBox(height: 16),
        _field(
          _kind == 'park' ? tr('שם הפארק *', 'Park name *') : tr('שם עסק *', 'Business name *'),
          _name,
          validator: (v) => v == null || v.isEmpty ? tr('שדה חובה', 'Required field') : null,
        ),
        // What the site and the app show with English chosen; empty, they
        // show the Hebrew name.
        if (_hasNameEn)
          _field(tr('שם באנגלית', 'Name in English'), _nameEn),
        _field(tr('Slug (כתובת הדף — ריק ייווצר מהשם)', 'Slug (the page address — left empty, it is made from the name)'), _slug),
        _field(tr('תיאור קצר (מוצג בכרטיס)', 'Short description (shown on the card)'), _shortDesc, maxLines: 2),
        _field(tr('אודות (מוצג בדף העסק)', 'About (shown on the business page)'), _fullDesc, maxLines: 6),
        const SizedBox(height: 16),
        Text(
          tr('תמונות', 'Photos'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        // Upload rather than a URL typed by hand: the person managing the
        // directory should not have to host a picture somewhere else first.
        // Each field still shows what is stored and stays editable, so the
        // photographs already on the WordPress site keep working.
        const SizedBox(height: 4),
        ImageUploadField(
          label: tr('לוגו', 'Logo'),
          controller: _logoUrl,
          folder: 'businesses/logo',
        ),
        const SizedBox(height: 14),
        ImageUploadField(
          label: tr('תמונת כריכה', 'Cover image'),
          controller: _coverUrl,
          folder: 'businesses/cover',
        ),
        const SizedBox(height: 6),
        Text(
          tr('תמונות נוספות מנוהלות בכרטיס ״גלריה״.', 'More photos are managed in the "Gallery" section.'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 12,
            color: AppColors.adminTextLight,
          ),
        ),
        if (_kind != 'park') ...[
        const SizedBox(height: 16),
        Text(
          tr('קשר', 'Contact'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _field(tr('טלפון', 'Phone'), _phone)),
            const SizedBox(width: 12),
            Expanded(child: _field('WhatsApp', _whatsapp)),
          ],
        ),
        Row(
          children: [
            Expanded(child: _field(tr('אימייל', 'Email'), _email)),
            const SizedBox(width: 12),
            Expanded(child: _field(tr('אתר', 'Website'), _website)),
          ],
        ),
        _field('Instagram', _instagram),
        _field(
          tr('קישור להזמנה', 'Order link'),
          _orderUrl,
          validator: _webAddress,
          hint: tr('Wolt, משלוחה או אתר ההזמנות שלכם', 'Wolt, Mishloha or your ordering site'),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _field(tr('קישור לתפריט', 'Menu link'), _menuUrl, validator: _webAddress)),
            const SizedBox(width: 12),
            Expanded(child: _field(tr('קישור להזמנת שולחן', 'Table booking link'), _reserveUrl, validator: _webAddress)),
          ],
        ),
        ],
        const SizedBox(height: 16),
        Text(
          tr('סיווג', 'Classification'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        _categoryPicker(),
        const SizedBox(height: 16),
        Text(
          tr('מיקום', 'Location'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        _field(
          tr('כתובת *', 'Address *'),
          _address,
          validator: (v) => v == null || v.isEmpty ? tr('שדה חובה', 'Required field') : null,
        ),
        // Without them the site's two buttons use the point or the address.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _field(tr('קישור Waze (לא חובה)', 'Waze link (optional)'), _wazeUrl, validator: _webAddress)),
            const SizedBox(width: 12),
            Expanded(child: _field(tr('קישור Google Maps (לא חובה)', 'Google Maps link (optional)'), _googleMapsUrl, validator: _webAddress)),
          ],
        ),
        neighborhoods.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => const SizedBox.shrink(),
          data: (hoods) => DropdownButtonFormField<String>(
            value: _neighborhoodId,
            decoration: InputDecoration(
              labelText: tr('שכונה', 'Neighbourhood'),
              labelStyle: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
            items: hoods
                .map(
                  (h) => DropdownMenuItem(
                    value: h['id'] as String,
                    child: Text(
                      h['name'] as String,
                      style: TextStyle(
                        fontFamily: AppFonts.rubik,
                        fontSize: 13,
                      ),
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _neighborhoodId = v),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _field('Latitude', _lat)),
            const SizedBox(width: 12),
            Expanded(child: _field('Longitude', _lng)),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          tr('סטטוס', 'Status'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _status,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
          items: [
            DropdownMenuItem(
              value: 'draft',
              child: Text(
                tr('טיוטה', 'Draft'),
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
            DropdownMenuItem(
              value: 'pending',
              child: Text(
                tr('ממתין לאישור', 'Pending approval'),
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
            DropdownMenuItem(
              value: 'active',
              child: Text(
                tr('פעיל', 'Active'),
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
            DropdownMenuItem(
              value: 'suspended',
              child: Text(
                tr('מושהה', 'Paused'),
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
            DropdownMenuItem(
              value: 'closed',
              child: Text(
                tr('סגור', 'Closed'),
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
          ],
          onChanged: (v) => setState(() => _status = v!),
        ),
      ],
    );
  }

  Widget _buildAttributesTab() {
    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        Text(
          tr('כשרות', 'Kosher'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _kosher,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
          items: [
            DropdownMenuItem(
              value: 'none',
              child: Text(
                tr('ללא', 'None'),
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
            DropdownMenuItem(
              value: 'rabbanut',
              child: Text(
                tr('רבנות', 'Rabbinate'),
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
            DropdownMenuItem(
              value: 'mehadrin',
              child: Text(
                tr('מהדרין', 'Mehadrin'),
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
            DropdownMenuItem(
              value: 'badatz',
              child: Text(
                tr('בד״ץ', 'Badatz'),
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
            // The fifth value of `kosher_level`. The site shows it as plain
            // "kosher"; without it here a business set to it opened with an
            // empty picker.
            DropdownMenuItem(
              value: 'other',
              child: Text(
                tr('כשר (אחר)', 'Kosher (other)'),
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
          ],
          onChanged: (v) => setState(() => _kosher = v!),
        ),
        const SizedBox(height: 12),
        Text(
          tr('רמת מחיר', 'Price level'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String?>(
          value: _priceLevel,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
          items: [
            DropdownMenuItem(
              value: null,
              child: Text(
                '—',
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
            DropdownMenuItem(
              value: '₪',
              child: Text(
                '₪',
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
            DropdownMenuItem(
              value: '₪₪',
              child: Text(
                '₪₪',
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
            DropdownMenuItem(
              value: '₪₪₪',
              child: Text(
                '₪₪₪',
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
            DropdownMenuItem(
              value: '₪₪₪₪',
              child: Text(
                '₪₪₪₪',
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
              ),
            ),
          ],
          onChanged: (v) => setState(() => _priceLevel = v),
        ),
        const SizedBox(height: 16),
        Text(
          tr('מאפיינים', 'Features'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            _toggle(
              tr('משלוחים', 'Delivery'),
              _hasDelivery,
              (v) => setState(() => _hasDelivery = v),
            ),
            _toggle(
              'Takeaway',
              _hasTakeaway,
              (v) => setState(() => _hasTakeaway = v),
            ),
            _toggle(
              tr('ישיבה בחוץ', 'Outdoor seating'),
              _hasOutdoor,
              (v) => setState(() => _hasOutdoor = v),
            ),
            _toggle(
              tr('נגיש', 'Accessible'),
              _isAccessible,
              (v) => setState(() => _isAccessible = v),
            ),
            _toggle(
              tr('חניה', 'Parking'),
              _hasParking,
              (v) => setState(() => _hasParking = v),
            ),
            _toggle(
              tr('ידידותי לחיות', 'Pet friendly'),
              _petFriendly,
              (v) => setState(() => _petFriendly = v),
            ),
            _toggle(
              tr('ידידותי לילדים', 'Kid friendly'),
              _kidFriendly,
              (v) => setState(() => _kidFriendly = v),
            ),
            _toggle('Wi-Fi', _hasWifi, (v) => setState(() => _hasWifi = v)),
            _toggle(
              tr('פתוח בשבת', 'Open on Shabbat'),
              _openOnShabbat,
              (v) => setState(() => _openOnShabbat = v),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          tr('קידום', 'Promotion'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        // The homepage's "recommended" strip takes a business marked
        // recommended at any time, or one promoted inside its dates below.
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            _toggle(
              tr('מומלץ (תמיד בדף הבית)', 'Recommended (always on the home page)'),
              _isRecommended,
              (v) => setState(() => _isRecommended = v),
            ),
            _toggle(
              tr('מאומת / Verified', 'Verified'),
              _isVerified,
              (v) => setState(() => _isVerified = v),
            ),
            _toggle(
              tr('לשלוח התראה כשהעסק עולה', 'Send a notification when it goes live'),
              _notifyOnPublish,
              (v) => setState(() => _notifyOnPublish = v),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // The client, 15 Dec: promoted stands after the places set by hand
        // and before everyone else, in all its categories, says "Sponsored"
        // on its cards, and ends by itself when the date passes.
        AdminSwitchRow(
          label: tr('מקודם (ממומן)', 'Promoted (sponsored)'),
          description: tr(
            'מופיע לפני שאר העסקים בכל הקטגוריות שלו ובדף הבית, עם התווית ״ממומן״',
            'Shown before other businesses in all its categories and on the home page, labelled "Sponsored"',
          ),
          value: _isFeatured,
          onChanged: (v) => setState(() => _isFeatured = v),
        ),
        if (_isFeatured) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: AdminDateField(
                  label: tr('מתאריך', 'From'),
                  value: _featuredStart.text,
                  onChanged: (v) => setState(() => _featuredStart.text = v ?? ''),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AdminDateField(
                  label: tr('עד תאריך (כולל)', 'Until (inclusive)'),
                  value: _featuredEnd.text,
                  onChanged: (v) => setState(() => _featuredEnd.text = v ?? ''),
                ),
              ),
            ],
          ),
          Text(
            _featuredEnd.text.isEmpty
                ? tr('ללא תאריך סיום העסק נשאר מקודם עד שתכבו את המתג.', 'With no end date it stays promoted until you switch it off.')
                : tr('הקידום נכבה לבד בסוף היום הזה.', 'The promotion ends by itself at the end of that day.'),
            style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, color: AppColors.adminTextLight),
          ),
        ],
        if (DateTime.tryParse(widget.business?['promoted_until'] as String? ?? '') case final until?
            when until.isAfter(DateTime.now()))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              tr('בנוסף, קידום שאושר במסך הקידומים פעיל עד ${_dateText(until.toIso8601String())}.',
                  'Also, a promotion approved on the Promotions screen runs until ${_dateText(until.toIso8601String())}.'),
              style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, color: AppColors.adminTextLight),
            ),
          ),
      ],
    );
  }

  // ── Featured window ──

  /// `2026-10-01` for a stored timestamp, on Israel's clock.
  static String _dateText(String? stored) {
    final d = israelFromStored(stored);
    if (d == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  static DateTime? _parseDate(String text) {
    final m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(text.trim());
    if (m == null) return null;
    return DateTime(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
    );
  }

  static String? _dateValidator(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    return _parseDate(v) == null ? 'YYYY-MM-DD' : null;
  }

  /// The start of the day for the first date and the end of it for the
  /// last, so "until the 31st" includes the 31st.
  static String? _dateForColumn(String text, {required bool endOfDay}) {
    final d = _parseDate(text);
    if (d == null) return null;
    final at = endOfDay ? DateTime(d.year, d.month, d.day, 23, 59, 59) : d;
    return israelToStored(at);
  }

  Widget _buildSeoTab() {
    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        AdminSeoPreview(
          listenTo: Listenable.merge([_name, _slug, _metaTitle, _metaDesc, _shortDesc, _fullDesc]),
          read: () => (
            title: _metaTitle.text.trim().isNotEmpty ? _metaTitle.text.trim() : _name.text.trim() + seoTitleSuffix,
            ownTitle: _metaTitle.text.trim().isNotEmpty,
            description: _metaDesc.text.trim().isNotEmpty
                ? _metaDesc.text.trim()
                : seoPlain(_shortDesc.text.trim().isNotEmpty ? _shortDesc.text : _fullDesc.text, 160),
            ownDescription: _metaDesc.text.trim().isNotEmpty,
            path: '/business/${_slug.text.trim()}/',
            keyword: null,
            text: null,
          ),
        ),
        _field('SEO Title', _metaTitle),
        _field('Meta Description', _metaDesc, maxLines: 3),
        _field('Meta Keywords', _metaKeywords),
        const SizedBox(height: 16),
        Text(
          'Open Graph',
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        _field('OG Title', _ogTitle),
        _field('OG Description', _ogDesc, maxLines: 3),
        // The site also falls back to this picture when there is no cover.
        ImageUploadField(
          label: tr('תמונת שיתוף (OG)', 'Share image (OG)'),
          controller: _ogImageUrl,
          folder: 'businesses/og',
        ),
        const SizedBox(height: 12),
        // Empty: the page's own address. Only for a page that copies another.
        _field(
          tr('כתובת קנונית (ריק — כתובת העמוד עצמו)', "Canonical URL (empty — the page's own address)"),
          _canonical,
          validator: (v) => (v ?? '').trim().isEmpty || RegExp(r'^https?://').hasMatch(v!.trim()) ? null : tr('קישור מלא, מתחיל ב-https://', 'A full link, starting with https://'),
        ),
        _toggle('Noindex', _noindex, (v) => setState(() => _noindex = v)),
      ],
    );
  }

  /// Empty, or an address a link can open ("wolt.com/…" is enough).
  String? _webAddress(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty || RegExp(r'^(https?://)?[^\s/:@]+\.[^\s/:@]{2,}([/?#:]\S*)?$', caseSensitive: false).hasMatch(s)) return null;
    return tr('כתובת אתר לא תקינה', 'Not a valid web address');
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    String? Function(String?)? validator,
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        validator: validator,
        style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
        decoration: InputDecoration(
          labelText: label,
          helperText: hint,
          labelStyle: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
        ),
      ),
    );
  }

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged) {
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12),
      ),
      selected: value,
      onSelected: onChanged,
      selectedColor: AppColors.midBlue.withValues(alpha: 0.15),
      checkmarkColor: AppColors.midBlue,
      side: BorderSide(color: value ? AppColors.midBlue : AppColors.border),
    );
  }

  // ── Opening hours ──
  //
  // Held as the week the person sees it, Monday first. The table's 0 = Sunday
  // is converted in the provider, so nothing here has to think about it.

  static Map<int, String> get _dayNames => {
    DateTime.monday: tr('שני', 'Monday'),
    DateTime.tuesday: tr('שלישי', 'Tuesday'),
    DateTime.wednesday: tr('רביעי', 'Wednesday'),
    DateTime.thursday: tr('חמישי', 'Thursday'),
    DateTime.friday: tr('שישי', 'Friday'),
    DateTime.saturday: tr('שבת', 'Saturday'),
    DateTime.sunday: tr('ראשון', 'Sunday'),
  };

  final Map<int, TextEditingController> _openCtl = {};
  final Map<int, TextEditingController> _closeCtl = {};
  final Map<int, bool> _dayClosed = {};
  bool _hoursLoaded = false;
  bool _hoursTouched = false;

  /// Postgres hands back `09:00:00`; the field takes and validates `09:00`.
  static String _hhmm(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final parts = raw.split(':');
    return parts.length >= 2 ? '${parts[0]}:${parts[1]}' : raw;
  }

  // ── Categories ──
  //
  // A business's categories live in `entity_categories`, not on the row, so
  // they are loaded and saved separately. The directory and the restaurants
  // screen both filter on this, so a business with none is invisible in every
  // category list — which is why it belongs in the editor rather than
  // somewhere else.
  Set<String> _categoryIds = {};
  bool _categoriesTouched = false;

  /// The categories and places as they were read, to write only what
  /// changed and to refresh the page of a category it was taken out of.
  Map<String, int?> _savedPlaces = {};

  /// The place typed for each category: 1 opens its page; empty is none.
  final _placeCtl = <String, TextEditingController>{};
  TextEditingController _placeOf(String categoryId) => _placeCtl.putIfAbsent(
    categoryId,
    () => TextEditingController(text: _savedPlaces[categoryId]?.toString() ?? ''),
  );

  Future<void> _loadCategories() async {
    final id = widget.business!['id'] as String;
    try {
      final places = await fetchBusinessPlaces(id);
      if (!mounted) return;
      setState(() {
        _savedPlaces = places;
        _categoryIds = places.keys.toSet();
      });
    } catch (_) {
      // Leave it empty; saving without touching it changes nothing.
    }
  }

  Widget _categoryPicker() {
    final categories = ref.watch(businessCategoriesProvider);

    return categories.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(),
      ),
      error: (_, _) => Text(
        tr('לא ניתן לטעון קטגוריות', 'Could not load categories'),
        style: TextStyle(
          fontFamily: AppFonts.rubik,
          fontSize: 12,
          color: AppColors.error,
        ),
      ),
      data: (list) {
        // Grouped by parent: the Services trades — electrician, plumber and
        // the rest — are children of Services, and in one flat run of chips
        // nothing said so. Each top-level category heads its own line, its
        // children after it.
        final roots = list.where((c) => c['parent_id'] == null).toList();
        final rootIds = roots.map((c) => c['id']).toSet();
        final childrenOf = <String, List<Map<String, dynamic>>>{};
        for (final c in list) {
          final parent = c['parent_id'] as String?;
          if (parent != null) childrenOf.putIfAbsent(parent, () => []).add(c);
        }
        // A child whose parent is hidden still needs a place to be picked.
        final orphans = list
            .where(
              (c) =>
                  c['parent_id'] != null && !rootIds.contains(c['parent_id']),
            )
            .toList();

        final leaves = roots
            .where((r) => (childrenOf[r['id']] ?? const []).isEmpty)
            .toList();
        final parents = roots
            .where((r) => (childrenOf[r['id']] ?? const []).isNotEmpty)
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('קטגוריות', 'Categories'),
              style: TextStyle(
                fontFamily: AppFonts.rubik,
                fontSize: 12,
                color: AppColors.adminTextMedium,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final c in leaves) _categoryChip(c)],
            ),
            for (final p in parents) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.adminContentBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.adminCardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // The parent itself can be picked too — a business can
                    // be filed under Services without naming a trade.
                    _categoryChip(p, bold: true),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 16),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final c in childrenOf[p['id']]!)
                            _categoryChip(c),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (orphans.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final c in orphans) _categoryChip(c)],
              ),
            ],
            _placeFields(list),
          ],
        );
      },
    );
  }

  /// The business's place in each category it is in (the client, 15 Dec).
  Widget _placeFields(List<Map<String, dynamic>> categories) {
    final mine = categories.where((c) => _categoryIds.contains(c['id'])).toList();
    if (mine.isEmpty) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('מיקום בקטגוריה', 'Position in category'),
            style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, color: AppColors.adminTextMedium),
          ),
          const SizedBox(height: 2),
          Text(
            tr('1 = ראשון בעמוד הקטגוריה. ריק = ללא מיקום קבוע. אם המקום תפוס, העסק שנמצא בו יורד מקום אחד.',
                '1 = first on the category page. Empty = no fixed place. If the place is taken, the business there moves down one.'),
            style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, color: AppColors.adminTextLight),
          ),
          const SizedBox(height: 8),
          for (final c in mine)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    child: TextFormField(
                      controller: _placeOf(c['id'] as String),
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: '-',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      c['name'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13, color: AppColors.navy),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Whether what is typed is a place: empty, or a whole number from 1.
  static bool _isPlace(String text) => text.trim().isEmpty || (int.tryParse(text.trim()) ?? 0) > 0;

  Widget _categoryChip(Map<String, dynamic> c, {bool bold = false}) {
    return FilterChip(
      label: Text(
        c['name'] as String,
        style: TextStyle(
          fontFamily: AppFonts.rubik,
          fontSize: 12,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      selected: _categoryIds.contains(c['id']),
      onSelected: (on) => setState(() {
        on ? _categoryIds.add(c['id'] as String) : _categoryIds.remove(c['id']);
        _categoriesTouched = true;
      }),
    );
  }

  final _bulkOpen = TextEditingController();
  final _bulkClose = TextEditingController();

  /// Copies the pair at the top into a run of days. Sunday to Thursday wraps
  /// around the end of the week, which is the ordinary Israeli working week.
  void _applyToAll(int from, int to) {
    final open = _bulkOpen.text.trim();
    final close = _bulkClose.text.trim();
    if (open.isEmpty || close.isEmpty) return;

    final days = from <= to
        ? [for (var d = from; d <= to; d++) d]
        : [
            for (var d = from; d <= DateTime.sunday; d++) d,
            for (var d = DateTime.monday; d <= to; d++) d,
          ];

    setState(() {
      for (final d in days) {
        _openCtl[d]!.text = open;
        _closeCtl[d]!.text = close;
        _dayClosed[d] = false;
      }
      _hoursTouched = true;
    });
  }

  Future<void> _loadHours() async {
    final id = widget.business!['id'] as String;
    try {
      final week = await ref.read(businessHoursProvider(id).future);
      if (!mounted) return;
      setState(() {
        for (var d = DateTime.monday; d <= DateTime.sunday; d++) {
          final row = week[d];
          _openCtl[d]!.text = _hhmm(row?['open_time'] as String?);
          _closeCtl[d]!.text = _hhmm(row?['close_time'] as String?);
          _dayClosed[d] = row == null
              ? false
              : (row['is_closed'] as bool? ?? false);
        }
        _hoursLoaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _hoursLoaded = true);
    }
  }

  Widget _buildHoursTab() {
    if (_isEditing && !_hoursLoaded) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        Text(
          tr('השאירו ריק אם השעות אינן ידועות. יום ללא שעות לא יוצג באפליקציה.', 'Leave empty if the hours are not known. A day without hours is not shown in the app.'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 12,
            color: AppColors.adminTextLight,
          ),
        ),
        const SizedBox(height: 14),

        // Most businesses keep the same hours Sunday to Thursday and differ
        // only on Friday and Saturday, so typing fourteen times is the
        // common case. This fills the week from one pair.
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.adminContentBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Expanded(child: _timeField(_bulkOpen, tr('פתיחה', 'Opens'), enabled: true)),
              const SizedBox(width: 8),
              Expanded(child: _timeField(_bulkClose, tr('סגירה', 'Closes'), enabled: true)),
              const SizedBox(width: 10),
              TextButton(
                onPressed: () => _applyToAll(DateTime.monday, DateTime.sunday),
                child: Text(
                  tr('החל על כל השבוע', 'Apply to the whole week'),
                  style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12),
                ),
              ),
              TextButton(
                onPressed: () =>
                    _applyToAll(DateTime.sunday, DateTime.thursday),
                child: Text(
                  tr('א׳–ה׳ בלבד', 'Sun–Thu only'),
                  style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (var day = DateTime.monday; day <= DateTime.sunday; day++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  child: Text(
                    _dayNames[day]!,
                    style: TextStyle(
                      fontFamily: AppFonts.rubik,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.adminTextDark,
                    ),
                  ),
                ),
                Expanded(
                  child: _timeField(
                    _openCtl[day]!,
                    tr('פתיחה', 'Opens'),
                    enabled: !(_dayClosed[day] ?? false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _timeField(
                    _closeCtl[day]!,
                    tr('סגירה', 'Closes'),
                    enabled: !(_dayClosed[day] ?? false),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  tr('סגור', 'Closed'),
                  style: TextStyle(
                    fontFamily: AppFonts.rubik,
                    fontSize: 12,
                    color: AppColors.adminTextLight,
                  ),
                ),
                Switch(
                  value: _dayClosed[day] ?? false,
                  onChanged: (v) => setState(() {
                    _dayClosed[day] = v;
                    _hoursTouched = true;
                  }),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// 24-hour HH:MM, which is what the column holds and what the app parses.
  Widget _timeField(
    TextEditingController controller,
    String hint, {
    required bool enabled,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      onChanged: (_) => _hoursTouched = true,
      style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontFamily: AppFonts.rubik,
          fontSize: 13,
          color: AppColors.adminTextLight,
        ),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 12,
        ),
        border: const OutlineInputBorder(),
      ),
      validator: (v) {
        if (!enabled || v == null || v.isEmpty) return null;
        return RegExp(r'^([01]?\d|2[0-3]):[0-5]\d$').hasMatch(v)
            ? null
            : 'HH:MM';
      },
    );
  }

  /// Only the days that say something are written. A day left blank stays
  /// unknown rather than becoming "closed", so the app can hide it instead of
  /// stating hours nobody gave.
  Map<int, ({String? open, String? close, bool closed})> _weekFromForm() {
    final week = <int, ({String? open, String? close, bool closed})>{};
    for (var d = DateTime.monday; d <= DateTime.sunday; d++) {
      final closed = _dayClosed[d] ?? false;
      final open = _openCtl[d]!.text.trim();
      final close = _closeCtl[d]!.text.trim();
      if (!closed && (open.isEmpty || close.isEmpty)) continue;
      week[d] = (
        open: open.isEmpty ? null : open,
        close: close.isEmpty ? null : close,
        closed: closed,
      );
    }
    return week;
  }

  /// A slug from the name when none was typed: the site's existing ones are
  /// the Hebrew name with hyphens for spaces (`דקר-בן-ימין`).
  static String _slugFrom(String name) => name
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}\s-]', unicode: true), '')
      .replaceAll(RegExp(r'[\s-]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');

  String? _t(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  /// Said at the top of the page and in a message at the bottom, since the
  /// page may be scrolled far from the top when Save is pressed.
  void _fail(String message) {
    setState(() => _error = message);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    setState(() => _error = null);

    // The required fields are checked here and said at the top of the page.
    if (_name.text.trim().isEmpty || _address.text.trim().isEmpty) {
      _fail(tr('שם העסק והכתובת הם שדות חובה.', 'The business name and address are required.'));
      return;
    }
    if (_dateValidator(_featuredStart.text) != null ||
        _dateValidator(_featuredEnd.text) != null) {
      _fail(tr('תאריכי הקידום צריכים להיות בפורמט YYYY-MM-DD.', 'The promotion dates must be in the format YYYY-MM-DD.'));
      return;
    }
    final from = _parseDate(_featuredStart.text), until = _parseDate(_featuredEnd.text);
    if (_isFeatured && from != null && until != null && until.isBefore(from)) {
      _fail(tr('תאריך סיום הקידום מוקדם מתאריך ההתחלה.', 'The promotion ends before it starts.'));
      return;
    }
    if (_categoryIds.any((c) => !_isPlace(_placeCtl[c]?.text ?? ''))) {
      _fail(tr('מיקום בקטגוריה הוא מספר שלם מ-1 ומעלה, או ריק.', 'A position in a category is a whole number from 1, or empty.'));
      return;
    }
    final badDay = [
      for (var d = DateTime.monday; d <= DateTime.sunday; d++)
        if (!(_dayClosed[d] ?? false) &&
            [_openCtl[d]!.text.trim(), _closeCtl[d]!.text.trim()].any(
              (t) =>
                  t.isNotEmpty &&
                  !RegExp(r'^([01]?\d|2[0-3]):[0-5]\d$').hasMatch(t),
            ))
          _dayNames[d]!,
    ];
    if (badDay.isNotEmpty) {
      _fail(tr('שעה לא תקינה ביום ${badDay.join(', ')} — HH:MM, למשל 09:00.', 'Invalid time on ${badDay.join(', ')} — HH:MM, for example 09:00.'));
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    if (_slug.text.trim().isEmpty) _slug.text = _slugFrom(_name.text);

    setState(() => _saving = true);

    final fields = <String, dynamic>{
      'logo_url': _t(_logoUrl),
      'cover_url': _t(_coverUrl),
      'og_image_url': _t(_ogImageUrl),
      'name': _name.text.trim(),
      if (_hasNameEn) 'name_en': _t(_nameEn),
      'slug': _slug.text.trim(),
      'short_description': _t(_shortDesc),
      'full_description': _t(_fullDesc),
      if (_hasHoursText) 'hours_text': _t(_hoursText),
      if (_hasGooglePlace) 'google_place_id': _t(_googlePlaceId),
      'kind': _kind,
      // A park has no contact details (the client's rule), so any typed
      // before switching the type are not kept.
      'phone': _kind == 'park' ? null : _t(_phone),
      'email': _kind == 'park' ? null : _t(_email),
      'website': _kind == 'park' ? null : _t(_website),
      'whatsapp': _kind == 'park' ? null : _t(_whatsapp),
      'instagram': _kind == 'park' ? null : _t(_instagram),
      'cta_order_url': _kind == 'park' ? null : _t(_orderUrl),
      'cta_menu_url': _kind == 'park' ? null : _t(_menuUrl),
      'cta_reserve_url': _kind == 'park' ? null : _t(_reserveUrl),
      'waze_url': _t(_wazeUrl),
      'google_maps_url': _t(_googleMapsUrl),
      'address': _address.text.trim(),
      'neighborhood_id': _neighborhoodId,
      'latitude': double.tryParse(_lat.text.trim()),
      'longitude': double.tryParse(_lng.text.trim()),
      'status': _status,
      'kosher_level': _kosher,
      'price_level': _priceLevel,
      'has_delivery': _hasDelivery,
      'has_takeaway': _hasTakeaway,
      'has_outdoor': _hasOutdoor,
      'is_accessible': _isAccessible,
      'has_parking': _hasParking,
      'pet_friendly': _petFriendly,
      'kid_friendly': _kidFriendly,
      'has_wifi': _hasWifi,
      'open_on_shabbat': _openOnShabbat,
      'is_featured': _isFeatured,
      'is_recommended': _isRecommended,
      'notify_on_publish': _notifyOnPublish,
      'featured_start': _dateForColumn(_featuredStart.text, endOfDay: false),
      'featured_end': _dateForColumn(_featuredEnd.text, endOfDay: true),
      'is_verified': _isVerified,
      'noindex': _noindex,
      'meta_title': _t(_metaTitle),
      'meta_description': _t(_metaDesc),
      'meta_keywords': _t(_metaKeywords),
      'og_title': _t(_ogTitle),
      'og_description': _t(_ogDesc),
      'canonical_url': _t(_canonical),
    };

    try {
      final notifier = ref.read(adminBusinessListProvider.notifier);

      // The row first: everything else hangs off its id.
      final String id;
      if (_rowId != null) {
        id = _rowId!;
        await notifier.updateBusiness(id, fields);
      } else {
        id = await notifier.createBusiness(fields);
        _createdId = id;
      }

      if (_hoursTouched) {
        await notifier.setHours(id, _weekFromForm());
        _hoursTouched = false;
        ref.invalidate(businessHoursProvider(id));
      }
      if (_categoriesTouched) {
        await notifier.setCategories(id, _categoryIds.toList());
        _categoriesTouched = false;
        ref.invalidate(adminBusinessCategoryNamesProvider);
      }
      final before = _savedPlaces.keys.toSet();
      for (final c in _categoryIds) {
        // Not shown, so not changed.
        final typed = _placeCtl[c]?.text.trim();
        if (typed == null) continue;
        final place = int.tryParse(typed);
        if (place == _savedPlaces[c]) continue;
        await notifier.setPosition(id, c, place);
        _savedPlaces = {..._savedPlaces, c: place};
      }
      if (_menuLoaded) {
        // Lines with no name are rows someone started and left; they are
        // dropped rather than saved blank.
        // Only what changed is written; an untouched menu is not.
        await saveMenuItems(
          id,
          _menuItems
              .where((m) => (m['name'] as String? ?? '').trim().isNotEmpty)
              .toList(),
        );
        ref.invalidate(adminMenuItemsProvider(id));
      }
      await _gallery.save(id);

      unawaited(refreshSite(businesses: [id], categories: before));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) _fail(tr('השמירה נכשלה: ${_errorText(e)}', 'Saving failed: ${_errorText(e)}'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// The database's refusal, in words the person can act on where it is one
  /// of the usual ones, and as it came otherwise.
  static String _errorText(Object e) {
    if (e is PostgrestException) {
      return switch (e.code) {
        '23505' => tr('כתובת ה-Slug כבר בשימוש אצל עסק אחר', 'The slug is already used by another business'),
        '23502' => tr('חסר שדה חובה (${e.message})', 'A required field is missing (${e.message})'),
        '42501' => tr('אין הרשאה לשמור — האם המשתמש מוגדר כמנהל?', 'No permission to save — is this user set up as an admin?'),
        _ => e.message,
      };
    }
    if (e is StorageException) return tr('העלאת תמונה נכשלה (${e.message})', 'Image upload failed (${e.message})');
    return '$e';
  }
}

// ─── Debouncer ───

/// Runs the search once typing pauses. The previous one fired a query for
/// every keystroke, each 400ms late, and the answers could land out of order:
/// the first letter's, slowest because it matches the most, often came last
/// and replaced the real result (typing "פאנל" listed 480 articles, 6 Nov).
class _Debouncer {
  final int milliseconds;
  _Debouncer({required this.milliseconds});
  Timer? _timer;
  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: milliseconds), action);
  }

  void cancel() => _timer?.cancel();
}

/// One editable menu line.
class _MenuItemRow extends StatelessWidget {
  final Map<String, dynamic> item;
  final ValueChanged<Map<String, dynamic>> onChanged;
  final VoidCallback onRemove;

  const _MenuItemRow({
    super.key,
    required this.item,
    required this.onChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final agorot = item['price_agorot'] as int?;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: _small(
              tr('קטגוריה', 'Category'),
              item['section'] as String? ?? '',
              (v) => onChanged({...item, 'section': v.isEmpty ? null : v}),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: _small(
              tr('שם *', 'Name *'),
              item['name'] as String? ?? '',
              (v) => onChanged({...item, 'name': v}),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: _small(
              tr('מחיר ₪', 'Price ₪'),
              // Stored in agorot; shown in shekels.
              agorot == null
                  ? ''
                  : (agorot % 100 == 0
                        ? '${agorot ~/ 100}'
                        : (agorot / 100).toStringAsFixed(2)),
              (v) {
                final shekels = double.tryParse(v.trim());
                onChanged({
                  ...item,
                  'price_agorot': shekels == null
                      ? null
                      : (shekels * 100).round(),
                });
              },
              keyboardType: TextInputType.number,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18, color: AppColors.error),
            onPressed: onRemove,
            tooltip: tr('הסרה', 'Remove'),
          ),
        ],
      ),
    );
  }

  Widget _small(
    String label,
    String value,
    ValueChanged<String> onChanged, {
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      initialValue: value,
      keyboardType: keyboardType,
      onChanged: onChanged,
      style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
