import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../../core/supabase/account_blocked.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../shared/share_text.dart';
import '../../../shared/widgets/block_user.dart';
import '../../../shared/widgets/network_photo.dart';
import '../../../shared/widgets/report_sheet.dart';
import '../../../shared/widgets/sign_in_action.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/widgets/m_account_widgets.dart' show mTr;
import '../models/post.dart';
import '../providers/post_providers.dart';

/// The address a shared recommendation carries: the website's page for it.
String postShareUrl(String id) => 'https://www.modiin4u.co.il/recommendations/?post=$id';

/// One recommendation in the feed and on a business's page.
///
/// No comments, badges or business replies: those are later stages.
class PostCard extends ConsumerStatefulWidget {
  final Post post;

  /// The one a notification or link opened.
  final bool highlighted;

  const PostCard({super.key, required this.post, this.highlighted = false});

  @override
  ConsumerState<PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<PostCard> {
  int _photo = 0;
  bool _expanded = false;

  Post get post => widget.post;

  void _toast(String message, {bool signIn = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(fontFamily: AppFonts.inter)),
        behavior: SnackBarBehavior.floating,
        action: signIn ? signInAction(context) : null,
      ),
    );
  }

  Future<void> _mark(Future<void> Function(PostMarksNotifier marks) write) async {
    if (ref.read(authProvider) == null) {
      _toast(mTr(context, 'Sign in first', 'יש להתחבר קודם'), signIn: true);
      return;
    }
    try {
      await write(ref.read(postMarksProvider.notifier));
    } catch (e) {
      final blocked = await refusedAsBlocked(e);
      if (!mounted) return;
      _toast(blocked ? accountBlockedMessage(context) : mTr(context, 'Could not save', 'לא ניתן היה לשמור'));
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(mTr(ctx, 'Delete this recommendation?', 'למחוק את ההמלצה?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(mTr(ctx, 'Cancel', 'ביטול'))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(mTr(ctx, 'Delete', 'מחיקה'), style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    // Read now: the card may be gone once the lists are read again.
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await deletePost(post);
      container.invalidate(feedPostsProvider);
      container.invalidate(postByIdProvider(post.id));
      if (post.businessId != null) container.invalidate(businessPostsProvider(post.businessId!));
    } catch (_) {
      if (mounted) _toast(mTr(context, 'Could not delete', 'לא ניתן היה למחוק'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authProvider.select((u) => u?.id));
    final marks = ref.watch(postMarksProvider);
    final mine = me != null && me == post.authorId;
    final meToo = marks.meToo.contains(post.id);
    final saved = marks.saved.contains(post.id);
    final count = marks.counts[post.id] ?? post.meTooCount;
    final name = post.authorName.isEmpty ? mTr(context, 'Resident', 'תושב/ת') : post.authorName;
    final place = post.placeName;
    final grey = TextStyle(fontFamily: AppFonts.inter, fontSize: 12, color: const Color(0xFF6D6D6D));

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.highlighted ? AppColors.midBlue : const Color(0xFFE7E7E7),
          width: widget.highlighted ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 4, 6),
            child: Row(
              children: [
                if (post.authorAvatarUrl != null) ...[
                  ClipOval(child: NetworkPhoto(url: post.authorAvatarUrl, width: 32, height: 32, icon: null)),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontFamily: AppFonts.inter, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
                if (post.isPending)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFFFEF5E1), borderRadius: BorderRadius.circular(50)),
                    child: Text(
                      mTr(context, 'Awaiting approval', 'ממתין לאישור'),
                      style: grey.copyWith(color: const Color(0xFF8A4B00)),
                    ),
                  ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded, size: 20, color: Color(0xFF6D6D6D)),
                  onSelected: (value) {
                    switch (value) {
                      case 'delete':
                        _delete();
                      case 'report':
                        showReportSheet(context, entityType: 'post', entityId: post.id);
                      case 'block':
                        confirmBlockUser(
                          context,
                          ref,
                          userId: post.authorId,
                          name: name,
                          entityType: 'post',
                          entityId: post.id,
                        );
                    }
                  },
                  itemBuilder: (context) => [
                    if (mine)
                      PopupMenuItem(value: 'delete', child: Text(mTr(context, 'Delete', 'מחיקה')))
                    else ...[
                      PopupMenuItem(value: 'report', child: Text(mTr(context, 'Report', 'דיווח'))),
                      PopupMenuItem(value: 'block', child: Text(mTr(context, 'Block user', 'חסימת משתמש'))),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (post.photos.isNotEmpty)
            AspectRatio(
              aspectRatio: 4 / 3,
              child: Stack(
                children: [
                  PageView.builder(
                    itemCount: post.photos.length,
                    onPageChanged: (i) => setState(() => _photo = i),
                    itemBuilder: (context, i) => LayoutBuilder(
                      builder: (context, box) =>
                          NetworkPhoto(url: post.photos[i], width: box.maxWidth, height: box.maxHeight),
                    ),
                  ),
                  if (post.photos.length > 1)
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(50)),
                        child: Text(
                          '${_photo + 1}/${post.photos.length}',
                          textDirection: TextDirection.ltr,
                          style: grey.copyWith(color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (place != null)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: post.placeRoute == null ? null : () => context.push(post.placeRoute!),
                    child: Text(
                      place,
                      style: TextStyle(
                        fontFamily: AppFonts.inter,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.midBlue,
                      ),
                    ),
                  ),
                if (post.neighborhood != null) Text(post.neighborhood!, style: grey),
                if (post.title != null) ...[
                  const SizedBox(height: 6),
                  Text(post.title!, style: TextStyle(fontFamily: AppFonts.inter, fontSize: 14, fontWeight: FontWeight.w600)),
                ],
                const SizedBox(height: 6),
                _body(context),
              ],
            ),
          ),
          if (post.isPending)
            const SizedBox(height: 12)
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: () => _mark((m) => m.toggleMeToo(post)),
                    icon: Icon(meToo ? IconsaxPlusBold.like_1 : IconsaxPlusLinear.like_1, size: 20),
                    label: Text(
                      '${mTr(context, 'Me too', 'גם אני')}${count > 0 ? ' · $count' : ''}',
                      style: TextStyle(fontFamily: AppFonts.inter, fontSize: 13),
                    ),
                    style: TextButton.styleFrom(foregroundColor: meToo ? AppColors.midBlue : const Color(0xFF3D3D3D)),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: mTr(context, 'Save', 'שמירה'),
                    onPressed: () => _mark((m) => m.toggleSaved(post)),
                    icon: Icon(saved ? IconsaxPlusBold.save_2 : IconsaxPlusLinear.save_2, size: 20),
                    color: saved ? AppColors.midBlue : const Color(0xFF3D3D3D),
                  ),
                  Builder(
                    builder: (context) => IconButton(
                      tooltip: mTr(context, 'Share', 'שיתוף'),
                      onPressed: () => shareText(context, [?place, postShareUrl(post.id)].join('\n')),
                      icon: const Icon(IconsaxPlusLinear.send_2, size: 20),
                      color: const Color(0xFF3D3D3D),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Three lines, then "more" — offered only when there is more.
  Widget _body(BuildContext context) {
    final style = TextStyle(fontFamily: AppFonts.inter, fontSize: 14, height: 1.45, color: const Color(0xFF3D3D3D));
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(text: post.body, style: style),
          maxLines: 3,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: box.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(post.body, style: style, maxLines: _expanded ? null : 3, overflow: _expanded ? null : TextOverflow.ellipsis),
            if (long && !_expanded)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _expanded = true),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(mTr(context, 'more', 'עוד'), style: style.copyWith(color: AppColors.midBlue)),
                ),
              ),
          ],
        );
      },
    );
  }
}
