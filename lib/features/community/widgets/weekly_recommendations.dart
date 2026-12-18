import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../shared/providers/blocked_users_provider.dart';
import '../../../shared/providers/hidden_content_provider.dart';
import '../../../shared/widgets/network_photo.dart';
import '../../auth/widgets/m_account_widgets.dart' show mTr;
import '../models/post.dart';
import '../providers/post_providers.dart';

/// "Recommended this week" on the Home screen. A card opens its post in the
/// Community tab. Takes no room at all when there is nothing to show.
class WeeklyRecommendations extends ConsumerWidget {
  const WeeklyRecommendations({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kIsWeb) return const SizedBox.shrink();
    final hidden = ref.watch(hiddenContentProvider);
    final blocked = ref.watch(blockedUsersProvider);
    final posts = (ref.watch(weeklyPostsProvider).valueOrNull ?? const <Post>[])
        .where((p) => !hidden.contains(p.id) && !blocked.containsKey(p.authorId))
        .toList();
    if (posts.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              mTr(context, 'Recommended this week', 'מומלצים השבוע'),
              style: TextStyle(
                fontFamily: AppFonts.inter,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1F1F1F),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // A row of its own height, so a larger phone font has room.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, p) in posts.indexed) ...[
                  if (i > 0) const SizedBox(width: 12),
                  _card(context, p),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Post p) {
    final grey = TextStyle(fontFamily: AppFonts.inter, fontSize: 12, color: const Color(0xFF6D6D6D));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.go('/community?post=${p.id}'),
      child: SizedBox(
        width: 200,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NetworkPhoto(url: p.photos.firstOrNull, width: 200, height: 130, radius: BorderRadius.circular(12)),
            const SizedBox(height: 8),
            Text(
              p.placeName ?? p.title ?? p.body,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontFamily: AppFonts.inter, fontSize: 14, fontWeight: FontWeight.w600),
            ),
            Row(
              children: [
                Expanded(child: Text(p.authorName, maxLines: 1, overflow: TextOverflow.ellipsis, style: grey)),
                if (p.meTooCount > 0) ...[
                  const Icon(IconsaxPlusLinear.like_1, size: 14, color: AppColors.midBlue),
                  const SizedBox(width: 4),
                  Text('${p.meTooCount}', style: grey),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
