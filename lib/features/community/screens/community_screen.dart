import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_fonts.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/providers/blocked_users_provider.dart';
import '../../../shared/providers/hidden_content_provider.dart';
import '../../auth/widgets/m_account_widgets.dart';
import '../../businesses/providers/business_providers.dart';
import '../../news/widgets/m_article_parts.dart';
import '../models/post.dart';
import '../providers/community_providers.dart';
import '../providers/post_providers.dart';
import '../widgets/community_widgets.dart';
import '../widgets/post_card.dart';
import 'web_community_screen.dart';

/// Community, at /community.
///
/// It opened with a feed written into the source — named residents, a
/// plumber's "phone number", a pothole at a real address — later emptied,
/// because there is no posts table. It is now built from what the client
/// really has: his Facebook group, his "share with us" form and his news,
/// all three set in the panel (Remote Config), so nothing here is invented
/// and he can change any of it. Figma has no Community frame.
///
/// Since 00098 the phone page is the feed of residents' recommendations; the
/// group, the form and the news stay under it.
class CommunityScreen extends ConsumerStatefulWidget {
  /// `?post=<id>`: what a notification or a shared link opens.
  final String? postId;

  const CommunityScreen({super.key, this.postId});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  String? _category;
  String? _neighborhood;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 1100) return const WebCommunityContent();
        return _buildMobile(context);
      },
    );
  }

  /// The top-level categories each business is filed under, so a post can be
  /// filtered by its place's.
  Map<String, Set<String>> _rootsByBusiness() {
    final rows = ref.watch(businessCategoryRowsProvider).valueOrNull ?? const [];
    final links = ref.watch(businessCategoryLinksProvider).valueOrNull ?? const [];
    final parents = {for (final r in rows) r['id'] as String: r['parent_id'] as String?};
    final out = <String, Set<String>>{};
    for (final link in links) {
      var id = link['category_id'] as String?;
      if (id == null || !parents.containsKey(id)) continue;
      while (parents[id] != null) {
        id = parents[id]!;
      }
      (out[link['entity_id'] as String] ??= {}).add(id!);
    }
    return out;
  }

  /// The filters, offering only what some post in the feed has.
  Widget _filters(List<Post> posts, Map<String, Set<String>> roots) {
    final used = {for (final p in posts) ...?roots[p.businessId]};
    final categories = [
      for (final r in ref.watch(businessCategoryRowsProvider).valueOrNull ?? const <Map<String, dynamic>>[])
        if (used.contains(r['id'])) BusinessCategory.fromJson(r),
    ];
    final hoods = {
      for (final p in posts)
        if (p.neighborhoodId != null && p.neighborhood != null) p.neighborhoodId!: p.neighborhood!,
    };

    Widget pick(String all, String? value, Map<String, String> options, ValueChanged<String?> onChanged) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE7E7E7)),
          borderRadius: BorderRadius.circular(50),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String?>(
            value: options.containsKey(value) ? value : null,
            isExpanded: true,
            style: TextStyle(fontFamily: AppFonts.inter, fontSize: 13, color: const Color(0xFF1F1F1F)),
            items: [
              DropdownMenuItem(value: null, child: Text(all)),
              for (final e in options.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: onChanged,
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          pick(
            mTr(context, 'All categories', 'כל הקטגוריות'),
            _category,
            {for (final c in categories) c.id: c.name},
            (v) => setState(() => _category = v),
          ),
          const SizedBox(width: 10),
          pick(
            mTr(context, 'All neighborhoods', 'כל השכונות'),
            _neighborhood,
            hoods,
            (v) => setState(() => _neighborhood = v),
          ),
        ],
      ),
    );
  }

  List<Widget> _feed() {
    final hidden = ref.watch(hiddenContentProvider);
    final blocked = ref.watch(blockedUsersProvider);
    bool visible(Post p) => !hidden.contains(p.id) && !blocked.containsKey(p.authorId);

    final feed = ref.watch(feedPostsProvider);
    final id = widget.postId;
    final opened = id == null ? null : ref.watch(postByIdProvider(id)).valueOrNull;
    final posts = (feed.valueOrNull ?? const <Post>[]).where(visible).toList();
    final roots = _rootsByBusiness();
    final shown = posts
        .where(
          (p) =>
              p.id != opened?.id &&
              (_category == null || (roots[p.businessId]?.contains(_category) ?? false)) &&
              (_neighborhood == null || p.neighborhoodId == _neighborhood),
        )
        .toList();

    return [
      if (posts.isNotEmpty) _filters(posts, roots),
      if (opened != null && visible(opened)) PostCard(key: ValueKey(opened.id), post: opened, highlighted: true),
      if (feed.isLoading && !feed.hasValue)
        const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
      else if (shown.isEmpty && opened == null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(
            mTr(context, 'No recommendations yet', 'עדיין אין המלצות'),
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: AppFonts.inter, fontSize: 14, color: const Color(0xFF6D6D6D)),
          ),
        )
      else
        for (final p in shown) PostCard(key: ValueKey(p.id), post: p),
    ];
  }

  Widget _buildMobile(BuildContext context) {
    final l = L.of(context);
    final settings = ref.watch(communitySettingsProvider).valueOrNull;
    final news = ref.watch(communityNewsProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Row(
                    children: [
                      const MBackArrow(color: Color(0xFF3D3D3D)),
                      Expanded(
                        child: Center(
                          child: Text(
                            l.communityTitle,
                            style: TextStyle(
                              fontFamily: AppFonts.inter,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1F1F1F),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 24),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(feedPostsProvider);
                      ref.invalidate(postByIdProvider);
                      ref.invalidate(postMarksProvider);
                      ref.invalidate(communitySettingsProvider);
                      ref.invalidate(communityNewsProvider);
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        // Room for the floating + button.
                        MediaQuery.paddingOf(context).bottom + 96,
                      ),
                      children: [
                        ..._feed(),
                        const SizedBox(height: 16),
                        CommunityCover(
                          title: l.communityTitle,
                          intro: l.communityIntro,
                          height: 170,
                        ),
                        if (settings?.facebookUrl != null) ...[
                          const SizedBox(height: 16),
                          CommunityLinkCard(
                            kind: CommunityLinkKind.facebook,
                            title: l.joinGroupTitle,
                            body: l.joinGroupBody,
                            cta: l.joinGroupCta,
                            url: settings!.facebookUrl!,
                          ),
                        ],
                        if (settings?.shareUrl != null) ...[
                          const SizedBox(height: 12),
                          CommunityLinkCard(
                            kind: CommunityLinkKind.share,
                            title: l.shareWithUsTitle,
                            body: l.shareWithUsBody,
                            cta: l.shareWithUsCta,
                            url: settings!.shareUrl!,
                          ),
                        ],
                        ...switch (news) {
                          AsyncData(value: final n?) => [
                            const SizedBox(height: 28),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    l.communityNews,
                                    style: TextStyle(
                                      fontFamily: AppFonts.inter,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF1F1F1F),
                                    ),
                                  ),
                                ),
                                if (n.articles.isNotEmpty)
                                  GestureDetector(
                                    onTap: () => context.push(
                                      '/news/category/${n.categoryId}',
                                    ),
                                    child: Text(
                                      l.seeAll,
                                      style: TextStyle(
                                        fontFamily: AppFonts.inter,
                                        fontSize: 14,
                                        color: const Color(0xFF123A72),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (n.articles.isEmpty)
                              Text(
                                l.noStoriesYet,
                                style: TextStyle(
                                  fontFamily: AppFonts.inter,
                                  fontSize: 14,
                                  color: const Color(0xFF6D6D6D),
                                ),
                              )
                            else
                              SizedBox(
                                height: 250,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: n.articles.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 12),
                                  itemBuilder: (context, i) => MNewsCard(
                                    article: n.articles[i],
                                    onTap: () => context.push(
                                      '/article/${n.articles[i].id}',
                                    ),
                                  ),
                                ),
                              ),
                          ],
                          AsyncLoading() => const [
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          ],
                          _ => const <Widget>[],
                        },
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
