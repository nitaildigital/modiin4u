import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_fonts.dart';
import '../../../shared/providers/blocked_users_provider.dart';
import '../../../shared/providers/hidden_content_provider.dart';
import '../../auth/widgets/m_account_widgets.dart';
import '../models/post.dart';
import '../providers/post_providers.dart';
import '../widgets/post_card.dart';

/// The recommendations the reader saved, at /saved-posts, from "Me".
class SavedPostsScreen extends ConsumerWidget {
  const SavedPostsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedPostsProvider);
    final hidden = ref.watch(hiddenContentProvider);
    final blocked = ref.watch(blockedUsersProvider);
    final posts = (saved.valueOrNull ?? const <Post>[])
        .where((p) => !hidden.contains(p.id) && !blocked.containsKey(p.authorId))
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(15, 10, 15, 16),
                  child: Row(
                    children: [
                      const MBackArrow(color: Color(0xFF3D3D3D)),
                      Expanded(
                        child: Center(
                          child: Text(
                            mTr(context, 'Saved recommendations', 'המלצות ששמרתי'),
                            style: TextStyle(fontFamily: AppFonts.inter, fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(width: 24),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(postMarksProvider);
                      ref.invalidate(savedPostsProvider);
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        if (saved.isLoading && !saved.hasValue)
                          const Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (posts.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 48),
                            child: Text(
                              mTr(
                                context,
                                'Nothing saved yet. Tap the bookmark on a recommendation to keep it here.',
                                'עדיין לא שמרתם המלצות. לחצו על הסימנייה בהמלצה כדי לשמור אותה כאן.',
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(fontFamily: AppFonts.inter, fontSize: 14, color: const Color(0xFF6D6D6D)),
                            ),
                          )
                        else
                          for (final p in posts) PostCard(key: ValueKey(p.id), post: p),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
