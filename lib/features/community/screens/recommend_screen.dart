import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/router/app_router.dart';
import '../../../core/supabase/account_blocked.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/widgets/m_account_widgets.dart';
import '../../businesses/services/photo_submission.dart';
import '../../realestate/providers/neighborhood_providers.dart';
import '../models/post.dart';
import '../providers/post_providers.dart';

/// Opens the form; someone signed out signs in first and lands on it.
void openRecommendForm(BuildContext context, WidgetRef ref, {String? businessId}) {
  final form = businessId == null ? '/recommend' : '/recommend?business=$businessId';
  context.push(ref.read(authProvider) == null ? '/login?next=${Uri.encodeComponent(form)}' : form);
}

/// A new recommendation, at /recommend (`?business=<id>` from its page).
class RecommendScreen extends ConsumerStatefulWidget {
  final String? businessId;

  const RecommendScreen({super.key, this.businessId});

  @override
  ConsumerState<RecommendScreen> createState() => _RecommendScreenState();
}

class _RecommendScreenState extends ConsumerState<RecommendScreen> {
  static const _maxPhotos = 5;

  final _search = TextEditingController();
  final _newName = TextEditingController();
  final _title = TextEditingController();
  final _body = TextEditingController();

  final _photos = <({Uint8List bytes, String name})>[];
  PlaceHit? _place;
  List<PlaceHit>? _hits;
  Timer? _debounce;

  /// Set once "Add new place" is chosen.
  bool _adding = false;
  String _newKind = 'business';
  String? _newNeighborhood;

  bool _noConnection = false;
  bool _terms = false;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final id = widget.businessId;
    if (id != null) {
      placeForBusiness(id).then((hit) {
        if (mounted && hit != null && _place == null && !_adding) setState(() => _place = hit);
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _newName.dispose();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final hits = await searchPlaces(q);
      // Not what an earlier, slower search answered.
      if (mounted && _search.text == q) setState(() => _hits = q.trim().length < 2 ? null : hits);
    });
  }

  Future<void> _pickPhotos() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(mTr(ctx, 'Choose from gallery', 'בחירה מהגלריה')),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(mTr(ctx, 'Take a photo', 'צילום תמונה')),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    try {
      final picker = ImagePicker();
      final List<XFile> picked;
      if (source == ImageSource.camera) {
        final one = await picker.pickImage(source: source, maxWidth: 2000, imageQuality: 85);
        picked = [?one];
      } else {
        picked = await picker.pickMultiImage(maxWidth: 2000, imageQuality: 85);
      }
      var tooLarge = false;
      for (final file in picked) {
        if (_photos.length >= _maxPhotos) break;
        final bytes = await file.readAsBytes();
        if (bytes.lengthInBytes > PhotoSubmissions.maxBytes) {
          tooLarge = true;
          continue;
        }
        _photos.add((bytes: bytes, name: file.name));
      }
      if (!mounted) return;
      setState(() => _error = tooLarge ? mTr(context, 'A photo over 10 MB was left out.', 'תמונה מעל 10MB לא צורפה.') : null);
    } catch (_) {
      if (mounted) setState(() => _error = mTr(context, 'Could not open the photos.', 'לא ניתן היה לפתוח את התמונות.'));
    }
  }

  /// The first thing still missing, or null when the form can be sent.
  String? _missing(bool needsTerms) {
    if (_photos.isEmpty) return mTr(context, 'Add at least one photo.', 'יש להוסיף לפחות תמונה אחת.');
    if (_adding) {
      if (_newName.text.trim().length < 2) return mTr(context, 'Enter the place’s name.', 'יש להזין את שם המקום.');
      if (_newNeighborhood == null) return mTr(context, 'Choose a neighborhood.', 'יש לבחור שכונה.');
    } else if (_place == null) {
      return mTr(context, 'Choose the place you are recommending.', 'יש לבחור את המקום שעליו ממליצים.');
    }
    if (_body.text.trim().length < 20) {
      return mTr(context, 'Write at least 20 characters.', 'יש לכתוב לפחות 20 תווים.');
    }
    if (!_noConnection) {
      return mTr(context, 'Confirm you have no business connection to this place.', 'יש לאשר שאין לכם קשר עסקי למקום.');
    }
    if (needsTerms && !_terms) return mTr(context, 'Accept the terms of use.', 'יש לאשר את תנאי השימוש.');
    return null;
  }

  Future<void> _send() async {
    if (_sending) return;
    final needsTerms = ref.read(needsUgcTermsProvider).valueOrNull ?? true;
    final missing = _missing(needsTerms);
    if (missing != null) {
      setState(() => _error = missing);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });
    final he = Localizations.localeOf(context).languageCode == 'he';
    try {
      final status = await submitPost(
        photos: _photos,
        acceptTerms: needsTerms,
        body: _body.text.trim(),
        title: _title.text.trim(),
        place: _adding ? null : _place,
        newPlaceName: _adding ? _newName.text.trim() : null,
        newPlaceKind: _adding ? _newKind : null,
        newPlaceNeighborhoodId: _adding ? _newNeighborhood : null,
      );
      if (!mounted) return;
      ref.invalidate(feedPostsProvider);
      if (_place != null) ref.invalidate(businessPostsProvider(_place!.id));
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(
            status == 'approved'
                ? mTr(ctx, 'Thanks! Your recommendation is published.', 'תודה! ההמלצה שלכם פורסמה.')
                : mTr(
                    ctx,
                    'Thanks! Your recommendation will appear after a short review',
                    'תודה! ההמלצה שלכם תופיע אחרי בדיקה קצרה',
                  ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(mTr(ctx, 'OK', 'אישור')))],
        ),
      );
      if (mounted) context.back('/community');
    } catch (e) {
      final blocked = await refusedAsBlocked(e);
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = blocked ? accountBlockedMessage(context) : postErrorMessage(e, he: he);
      });
    }
  }

  TextStyle get _label => TextStyle(fontFamily: AppFonts.inter, fontSize: 14, fontWeight: FontWeight.w600);

  InputDecoration _field(String hint) => InputDecoration(
    hintText: hint,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  @override
  Widget build(BuildContext context) {
    final signedIn = ref.watch(authProvider.select((u) => u != null));
    // Watched from the start, so it is answered by the time Publish is tapped.
    final needsTerms = ref.watch(needsUgcTermsProvider).valueOrNull;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(15, 10, 15, 8),
                  child: Row(
                    children: [
                      MBackArrow(color: const Color(0xFF3D3D3D), onTap: () => context.back('/community')),
                      Expanded(
                        child: Center(child: Text(mTr(context, 'New recommendation', 'המלצה חדשה'), style: _label)),
                      ),
                      const SizedBox(width: 24),
                    ],
                  ),
                ),
                Expanded(child: signedIn ? _form(needsTerms) : _signedOut()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// A link or a restored page can arrive here without an account.
  Widget _signedOut() => Center(
    child: FilledButton(
      onPressed: () => context.push(
        '/login?next=${Uri.encodeComponent(GoRouterState.of(context).uri.toString())}',
      ),
      child: Text(mTr(context, 'Sign in to recommend', 'התחברו כדי להמליץ')),
    ),
  );

  Widget _form(bool? needsTerms) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Text(mTr(context, 'Photos (1-5)', 'תמונות (1–5)'), style: _label),
        const SizedBox(height: 8),
        SizedBox(
          height: 88,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (var i = 0; i < _photos.length; i++)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(_photos[i].bytes, width: 88, height: 88, fit: BoxFit.cover, cacheWidth: 264),
                      ),
                      PositionedDirectional(
                        top: 0,
                        end: 0,
                        child: IconButton(
                          tooltip: mTr(context, 'Remove', 'הסרה'),
                          visualDensity: VisualDensity.compact,
                          style: IconButton.styleFrom(backgroundColor: Colors.black54),
                          icon: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
                          onPressed: _sending ? null : () => setState(() => _photos.removeAt(i)),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_photos.length < _maxPhotos)
                OutlinedButton(
                  onPressed: _sending ? null : _pickPhotos,
                  style: OutlinedButton.styleFrom(
                    fixedSize: const Size(88, 88),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Icon(Icons.add_a_photo_outlined),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(mTr(context, 'The place', 'המקום'), style: _label),
        const SizedBox(height: 8),
        ..._placeFields(),
        const SizedBox(height: 20),
        TextField(
          controller: _title,
          maxLength: 80,
          decoration: _field(mTr(context, 'Title (optional)', 'כותרת (לא חובה)')),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _body,
          minLines: 4,
          maxLines: 8,
          maxLength: 500,
          decoration: _field(mTr(context, 'What do you recommend? (20-500 characters)', 'על מה אתם ממליצים? (20–500 תווים)')),
        ),
        CheckboxListTile(
          value: _noConnection,
          onChanged: (v) => setState(() => _noConnection = v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          title: Text(
            mTr(context, 'I have no business connection to this place', 'אין לי קשר עסקי למקום הזה'),
            style: TextStyle(fontFamily: AppFonts.inter, fontSize: 13),
          ),
        ),
        if (needsTerms == true)
          CheckboxListTile(
            value: _terms,
            onChanged: (v) => setState(() => _terms = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: Text(
              mTr(context, 'I accept the terms of use', 'אני מאשר/ת את תנאי השימוש'),
              style: TextStyle(fontFamily: AppFonts.inter, fontSize: 13),
            ),
            secondary: TextButton(
              onPressed: () => context.push('/terms'),
              child: Text(mTr(context, 'Read', 'לקריאה')),
            ),
          ),
        if (_error != null) ...[
          const SizedBox(height: 4),
          Text(_error!, style: TextStyle(fontFamily: AppFonts.inter, fontSize: 13, color: AppColors.error)),
        ],
        const SizedBox(height: 12),
        SizedBox(
          height: 48,
          child: FilledButton(
            onPressed: _sending ? null : _send,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.midBlue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
            ),
            child: _sending
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(mTr(context, 'Publish', 'פרסום'), style: _label.copyWith(color: Colors.white)),
          ),
        ),
      ],
    );
  }

  List<Widget> _placeFields() {
    if (_place != null && !_adding) {
      return [
        InputChip(
          label: Text([_place!.name, ?_place!.neighborhood].join(' · ')),
          // The theme's chip text has no colour of its own and came out white
          // on the white chip.
          labelStyle: const TextStyle(color: AppColors.navy, fontSize: 13),
          onDeleted: _sending ? null : () => setState(() => _place = null),
        ),
      ];
    }
    if (_adding) {
      final hoods = ref.watch(activeNeighborhoodsProvider).valueOrNull ?? const <Neighborhood>[];
      return [
        TextField(controller: _newName, maxLength: 80, decoration: _field(mTr(context, 'Place name', 'שם המקום'))),
        Wrap(
          spacing: 8,
          children: [
            for (final (kind, label) in [
              ('business', mTr(context, 'Business', 'עסק')),
              ('park', mTr(context, 'Park', 'פארק')),
            ])
              ChoiceChip(
                label: Text(label),
                labelStyle: const TextStyle(color: AppColors.navy, fontSize: 13),
                selected: _newKind == kind,
                onSelected: (_) => setState(() => _newKind = kind),
              ),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _newNeighborhood,
          isExpanded: true,
          decoration: _field(mTr(context, 'Neighborhood', 'שכונה')),
          hint: Text(mTr(context, 'Neighborhood', 'שכונה')),
          items: [for (final n in hoods) DropdownMenuItem(value: n.id, child: Text(n.name))],
          onChanged: (v) => setState(() => _newNeighborhood = v),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => setState(() => _adding = false),
            child: Text(mTr(context, 'Back to search', 'חזרה לחיפוש')),
          ),
        ),
      ];
    }
    final hits = _hits;
    return [
      TextField(
        controller: _search,
        onChanged: _onSearch,
        decoration: _field(mTr(context, 'Search a business, park or event', 'חיפוש עסק, פארק או אירוע')),
      ),
      if (hits != null)
        for (final h in hits)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(h.name),
            subtitle: Text(
              [
                switch (h.kind) {
                  'event' => mTr(context, 'Event', 'אירוע'),
                  'park' => mTr(context, 'Park', 'פארק'),
                  _ => mTr(context, 'Business', 'עסק'),
                },
                ?h.neighborhood,
              ].join(' · '),
            ),
            onTap: () => setState(() {
              _place = h;
              _hits = null;
              _search.clear();
            }),
          ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: () => setState(() {
            _adding = true;
            _newName.text = _search.text.trim();
          }),
          icon: const Icon(Icons.add_location_alt_outlined, size: 18),
          label: Text(mTr(context, 'Add new place', 'הוספת מקום חדש')),
        ),
      ),
    ];
  }
}
