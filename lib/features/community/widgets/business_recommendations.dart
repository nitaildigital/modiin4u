import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../shared/providers/blocked_users_provider.dart';
import '../../../shared/providers/hidden_content_provider.dart';
import '../../auth/widgets/m_account_widgets.dart' show mTr;
import '../providers/post_providers.dart';
import '../screens/recommend_screen.dart' show openRecommendForm;
import 'post_card.dart';

/// "Recommended by residents" on a business's page: how many, the latest
/// ones, and a way to add one. The app's only — accounts are the app's.
class BusinessRecommendations extends ConsumerStatefulWidget {
  final String businessId;

  const BusinessRecommendations({super.key, required this.businessId});

  @override
  ConsumerState<BusinessRecommendations> createState() => _BusinessRecommendationsState();
}

class _BusinessRecommendationsState extends ConsumerState<BusinessRecommendations> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return const SizedBox.shrink();
    final list = ref.watch(businessPostsProvider(widget.businessId)).valueOrNull;
    // Still loading, or not readable: no section at all.
    if (list == null) return const SizedBox.shrink();
    final hidden = ref.watch(hiddenContentProvider);
    final blocked = ref.watch(blockedUsersProvider);
    final posts = list.where((p) => !hidden.contains(p.id) && !blocked.containsKey(p.authorId)).toList();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE7E7E7)))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${mTr(context, 'Recommended by residents', 'מומלץ על ידי תושבים')}'
            '${posts.isEmpty ? '' : ' (${posts.length})'}',
            style: TextStyle(
              fontFamily: AppFonts.inter,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F1F1F),
            ),
          ),
          const SizedBox(height: 12),
          for (final p in _all ? posts : posts.take(3)) PostCard(key: ValueKey(p.id), post: p),
          if (!_all && posts.length > 3)
            TextButton(
              onPressed: () => setState(() => _all = true),
              child: Text(mTr(context, 'Show all', 'לכל ההמלצות')),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: () => openRecommendForm(context, ref, businessId: widget.businessId),
              icon: const Icon(Icons.add, size: 18),
              label: Text(mTr(context, 'Add a recommendation', 'הוספת המלצה')),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.midBlue),
            ),
          ),
        ],
      ),
    );
  }
}
