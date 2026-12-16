import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import '../../../core/time/israel_time.dart';
import '../../../core/theme/app_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import '../../../core/theme/app_colors.dart';
import '../../../core/supabase/supabase_config.dart';
import '../../../shared/widgets/network_photo.dart';
import '../../news/models/article_body.dart';
import '../providers/admin_articles_provider.dart';
import '../providers/admin_authors_provider.dart';
import 'admin_authors_page.dart';
import '../ui/admin_kit.dart';
import '../widgets/admin_rich_editor.dart';
import '../widgets/article_banner_fields.dart';
import '../widgets/article_extras_fields.dart';
import '../widgets/image_size.dart';
import '../widgets/image_upload_field.dart';
import '../widgets/admin_load_error.dart';
import '../widgets/seo_preview.dart';
import '../admin_language.dart';

class AdminArticlesScreen extends ConsumerStatefulWidget {
  const AdminArticlesScreen({super.key});

  @override
  ConsumerState<AdminArticlesScreen> createState() =>
      _AdminArticlesScreenState();
}

class _AdminArticlesScreenState extends ConsumerState<AdminArticlesScreen> {
  String _statusFilter = '';
  bool _loadingMore = false;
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
    final articlesAsync = ref.watch(adminArticleListProvider);
    final notifier = ref.watch(adminArticleListProvider.notifier);
    final isWide = MediaQuery.of(context).size.width > 900;

    return Column(
      children: [
        // ─── Toolbar (CRM-style) ───
        AdminListToolbar(
          search: AdminSearchField(
            controller: _searchController,
            width: isWide ? 320 : 200,
            hint: tr('חיפוש כתבה...', 'Search articles...'),
            onChanged: (v) => _debouncer.run(() {
              ref
                  .read(adminArticleListProvider.notifier)
                  .setSearch(v.isEmpty ? null : v);
            }),
          ),
          filters: [
            AdminFilterChip(tr('הכל', 'All'), _statusFilter.isEmpty, () {
              setState(() => _statusFilter = '');
              ref
                  .read(adminArticleListProvider.notifier)
                  .setStatusFilter(null);
            }),
            AdminFilterChip(tr('פורסם', 'Published'), _statusFilter == 'published', () {
              setState(() => _statusFilter = 'published');
              ref
                  .read(adminArticleListProvider.notifier)
                  .setStatusFilter('published');
            }),
            AdminFilterChip(tr('מתוזמן', 'Scheduled'), _statusFilter == 'scheduled', () {
              setState(() => _statusFilter = 'scheduled');
              ref
                  .read(adminArticleListProvider.notifier)
                  .setStatusFilter('scheduled');
            }),
            AdminFilterChip(tr('טיוטה', 'Draft'), _statusFilter == 'draft', () {
              setState(() => _statusFilter = 'draft');
              ref
                  .read(adminArticleListProvider.notifier)
                  .setStatusFilter('draft');
            }),
            AdminFilterChip(tr('ארכיון', 'Archive'), _statusFilter == 'archived', () {
              setState(() => _statusFilter = 'archived');
              ref
                  .read(adminArticleListProvider.notifier)
                  .setStatusFilter('archived');
            }),
          ],
          // `valueOrNull`, not `whenData(...).value`: the latter rethrows
          // on a failed load and greys the whole section instead of
          // letting the table below show the error and a retry.
          count: switch (articlesAsync.valueOrNull) {
            final list? => notifier.hasMore
                ? tr('${list.length} מתוך ${notifier.totalCount} כתבות', '${list.length} of ${notifier.totalCount} articles')
                : tr('${notifier.totalCount} כתבות', '${notifier.totalCount} articles'),
            null => null,
          },
          actions: [
            AdminToolbarButton(
              label: tr('כותבים', 'Authors'),
              icon: Icons.person_outline,
              primary: false,
              onPressed: () => AdminEditorPage.open<void>(context, const AdminAuthorsPage()),
            ),
            const SizedBox(width: 8),
            AdminToolbarButton(
              label: tr('באנרים לכל הכתבות', 'Banners for all articles'),
              icon: Icons.view_agenda_outlined,
              primary: false,
              onPressed: () => AdminEditorPage.open<void>(context, const _ArticleBannerDefaultsPage()),
            ),
            const SizedBox(width: 8),
            AdminToolbarButton(
              label: tr('כתבה חדשה', 'New article'),
              onPressed: () => _showArticleEditor(context, ref),
            ),
          ],
        ),

        // ─── Table ───
        Expanded(
          child: articlesAsync.when(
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
                    tr('שגיאה בטעינת כתבות', 'Error loading articles'),
                    style: TextStyle(
                      fontFamily: AppFonts.rubik,
                      color: AppColors.error,
                    ),
                  ),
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
                        ref.read(adminArticleListProvider.notifier).load(),
                    child: Text(tr('נסה שוב', 'Try again')),
                  ),
                ],
              ),
            ),
            data: (articles) {
              if (articles.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.article_outlined,
                        size: 48,
                        color: AppColors.grayLight.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        tr('אין כתבות', 'No articles'),
                        style: TextStyle(
                          fontFamily: AppFonts.rubik,
                          color: AppColors.grayText,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  Expanded(
                    child: _ArticleTable(
                      articles: articles,
                      isWide: isWide,
                      onTap: (a) =>
                          _showArticleEditor(context, ref, article: a),
                      onAction: _handleAction,
                    ),
                  ),

                  // Rows are fetched a page at a time, and there are more
                  // articles than one page. Without this the oldest ones
                  // could not be reached, let alone edited.
                  if (notifier.hasMore)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(
                            color: AppColors.adminCardBorder,
                            width: 1,
                          ),
                        ),
                      ),
                      child: Center(
                        child: OutlinedButton.icon(
                          onPressed: _loadingMore ? null : _loadMore,
                          icon: _loadingMore
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.expand_more, size: 18),
                          label: Text(
                            tr('טען עוד (${notifier.totalCount - articles.length} נותרו)', 'Load more (${notifier.totalCount - articles.length} left)'),
                            style: TextStyle(
                              fontFamily: AppFonts.inter,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      await ref.read(adminArticleListProvider.notifier).loadMore();
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _handleAction(String action, Map<String, dynamic> article) {
    final notifier = ref.read(adminArticleListProvider.notifier);
    final id = article['id'] as String;
    switch (action) {
      case 'edit':
        _showArticleEditor(context, ref, article: article);
      case 'publish':
        // No story goes live without its main picture (the client, 10 Dec):
        // Discover shows nothing for a story without one.
        if (((article['cover_image_url'] as String?) ?? '').trim().isEmpty) {
          _noImage(context);
          return;
        }
        runAdminAction(context, () => notifier.updateStatus(id, 'published'));
      case 'draft':
        runAdminAction(context, () => notifier.updateStatus(id, 'draft'));
      case 'archive':
        runAdminAction(context, () => notifier.updateStatus(id, 'archived'));
    }
  }

  Future<void> _showArticleEditor(
    BuildContext context,
    WidgetRef ref, {
    Map<String, dynamic>? article,
  }) async {
    // The list holds only what it shows, not the body or the SEO fields, so
    // an existing article is read whole before its editor opens (6 Nov).
    var full = article;
    if (article != null) {
      final ok = await runAdminAction(context, () async {
        full = await ref
            .read(adminArticleListProvider.notifier)
            .fullArticle(article['id'] as String);
      });
      if (!ok || !context.mounted) return;
    }
    // A page of its own rather than a small dialog (7 Oct).
    AdminEditorPage.open<void>(context, _ArticleEditorDialog(article: full));
  }
}

// ─── Article Table ───

class _ArticleTable extends StatelessWidget {
  final List<Map<String, dynamic>> articles;
  final bool isWide;
  final void Function(Map<String, dynamic>) onTap;
  final void Function(String, Map<String, dynamic>) onAction;
  const _ArticleTable({
    required this.articles,
    required this.isWide,
    required this.onTap,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AdminTableHeader(
          children: [
            _Col(tr('כותרת', 'Title'), flex: 4),
            if (isWide) _Col(tr('קטגוריה', 'Category'), flex: 2),
            if (isWide) _Col(tr('סטטוס', 'Status'), flex: 1),
            if (isWide) _Col(tr('צפיות', 'Views'), flex: 1),
            _Col('SEO', flex: 1),
            if (isWide) _Col(tr('תאריך', 'Date'), flex: 2),
            const SizedBox(width: 40),
          ],
        ),
        Expanded(
          child: ListView.builder(
            itemCount: articles.length,
            itemBuilder: (_, i) {
              final a = articles[i];
              final status = a['status'] as String? ?? 'draft';
              final views = a['view_count'] as int? ?? 0;
              final hasMeta =
                  (a['meta_description'] as String?)?.isNotEmpty == true;
              final hasSlug = (a['slug'] as String?)?.isNotEmpty == true;
              final isFeatured = a['is_featured'] as bool? ?? false;
              final isBreaking = a['is_breaking'] as bool? ?? false;
              final publishedAt = a['published_at'] as String?;

              final coverUrl = a['cover_image_url'] as String?;
              // Absent when the lookup failed, empty when the article is
              // filed nowhere; only the second is "—".
              final categoryNames = a['category_names'] as List<String>?;

              return AdminTableRow(
                onTap: () => onTap(a),
                child: Row(
                  children: [
                    // Cover image thumbnail
                    if (coverUrl != null) ...[
                      // A small copy at the size it is drawn, not the full
                      // upload (6 Nov) — see NetworkPhoto.
                      NetworkPhoto(
                        url: coverUrl,
                        width: 52,
                        height: 36,
                        radius: BorderRadius.circular(6),
                        gradient: const [AppColors.surfaceLight, AppColors.surfaceLight],
                        icon: Icons.broken_image,
                        iconSize: 16,
                        iconColor: AppColors.grayLight,
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (isBreaking)
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(end: 6),
                                  child: Icon(
                                    Icons.bolt,
                                    size: 14,
                                    color: AppColors.error,
                                  ),
                                ),
                              if (isFeatured)
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(end: 6),
                                  child: Icon(
                                    Icons.star,
                                    size: 14,
                                    color: AppColors.gold,
                                  ),
                                ),
                              Flexible(
                                child: Text(
                                  a['title'] as String? ?? '',
                                  style: TextStyle(
                                    fontFamily: AppFonts.rubik,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.navy,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            a['slug'] as String? ?? '',
                            style: TextStyle(
                              fontFamily: AppFonts.rubik,
                              fontSize: 11,
                              color: AppColors.grayLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Category
                    if (isWide)
                      Expanded(
                        flex: 2,
                        child: categoryNames == null
                            ? const SizedBox.shrink()
                            : categoryNames.isEmpty
                            ? Text(
                                '—',
                                style: TextStyle(
                                  fontFamily: AppFonts.rubik,
                                  fontSize: 12,
                                  color: AppColors.grayLight,
                                ),
                              )
                            : Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: [
                                  for (final name in categoryNames)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.midBlue.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          6,
                                        ),
                                      ),
                                      child: Text(
                                        name,
                                        style: TextStyle(
                                          fontFamily: AppFonts.rubik,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.midBlue,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                              ),
                      ),
                    if (isWide) Expanded(flex: 1, child: _StatusPill(status)),
                    if (isWide)
                      Expanded(
                        flex: 1,
                        child: Text(
                          '$views',
                          style: TextStyle(
                            fontFamily: AppFonts.rubik,
                            fontSize: 13,
                            color: AppColors.grayText,
                          ),
                        ),
                      ),
                    Expanded(
                      flex: 1,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            hasMeta ? Icons.check_circle : Icons.cancel,
                            size: 14,
                            color: hasMeta
                                ? AppColors.success
                                : AppColors.error.withValues(alpha: 0.4),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            hasSlug ? Icons.check_circle : Icons.cancel,
                            size: 14,
                            color: hasSlug
                                ? AppColors.success
                                : AppColors.error.withValues(alpha: 0.4),
                          ),
                        ],
                      ),
                    ),
                    if (isWide)
                      Expanded(
                        flex: 2,
                        child: Text(
                          publishedAt != null
                              ? _formatDate(publishedAt)
                              : tr('לא פורסם', 'Not published'),
                          style: TextStyle(
                            fontFamily: AppFonts.rubik,
                            fontSize: 12,
                            color: AppColors.grayText,
                          ),
                        ),
                      ),
                    PopupMenuButton<String>(
                      icon: const Icon(
                        Icons.more_vert,
                        size: 18,
                        color: AppColors.grayLight,
                      ),
                      onSelected: (v) => onAction(v, a),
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
                        if (status != 'published')
                          PopupMenuItem(
                            value: 'publish',
                            child: Text(
                              tr('פרסם', 'Publish'),
                              style: TextStyle(
                                fontFamily: AppFonts.rubik,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        if (status != 'draft')
                          PopupMenuItem(
                            value: 'draft',
                            child: Text(
                              tr('החזר לטיוטה', 'Back to draft'),
                              style: TextStyle(
                                fontFamily: AppFonts.rubik,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        if (status != 'archived')
                          PopupMenuItem(
                            value: 'archive',
                            child: Text(
                              tr('העבר לארכיון', 'Move to archive'),
                              style: TextStyle(
                                fontFamily: AppFonts.rubik,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        // An item reading "delete" stood here. It asked
                        // for confirmation and then archived the article —
                        // exactly what "העבר לארכיון" above it does. There
                        // is no permanent delete for an article: removing
                        // one would take its comments with it. Offering the
                        // word without the deed helped nobody.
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

  String _formatDate(String iso) {
    try {
      // Stored in UTC; an article published after 21:00 in Modiin belongs to
      // the next day in UTC, so the date is taken on Israel's clock.
      final d = toIsrael(DateTime.parse(iso));
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return iso;
    }
  }
}

// ─── Article Editor Dialog ───

class _ArticleEditorDialog extends ConsumerStatefulWidget {
  final Map<String, dynamic>? article;
  const _ArticleEditorDialog({this.article});

  @override
  ConsumerState<_ArticleEditorDialog> createState() =>
      _ArticleEditorDialogState();
}

class _ArticleEditorDialogState extends ConsumerState<_ArticleEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  late final TextEditingController _title;
  late final TextEditingController _subtitle;
  late final TextEditingController _slug;
  late final TextEditingController _body;
  late final TextEditingController _excerpt;
  late final TextEditingController _coverImageUrl;
  late final TextEditingController _source;
  late final TextEditingController _credit;

  /// Who wrote it (`authors`, 00091); null is the newsroom, the default.
  String? _authorId;

  /// The main picture's size, measured as it is chosen, for the warning under
  /// 1200 px and for the site's share tags; null until measured, or when it
  /// cannot be. [_measuredUrl] is the address it belongs to.
  Size? _coverSize;
  String _measuredUrl = '';
  bool _measuring = false;
  Timer? _measureTimer;

  /// The categories the article was filed under when the editor opened —
  /// null until they have loaded. Saving compares against this and moves only
  /// the links the person added or took away.
  Set<String>? _originalCategoryIds;
  Set<String> _categoryIds = {};
  bool _categoriesFailed = false;

  /// In the reader's zone; converted to UTC on the way out. Written only when
  /// [_publishedAtChanged] — the date is the article's, not the last save's.
  DateTime? _publishedAt;
  bool _publishedAtChanged = false;

  // SEO
  late final TextEditingController _seoTitle;
  late final TextEditingController _metaDesc;
  late final TextEditingController _metaKeywords;
  late final TextEditingController _focusKeyword;
  late final TextEditingController _ogTitle;
  late final TextEditingController _ogDesc;
  late final TextEditingController _canonical;

  String _status = 'draft';
  bool _isBreaking = false;
  bool _isFeatured = false;
  bool _isPinned = false;
  bool _isSponsored = false;
  bool _isMembersOnly = false;
  /// "Send a notification when published" (`notify_on_publish`,
  /// migration 00045). On for a new row; a row from before notifications
  /// existed opens with it off. Ticking it on a row that is already live and
  /// was never announced sends one; clearing it before the notification
  /// goes out cancels it.
  bool _notifyOnPublish = true;
  bool _noindex = false;
  bool _nofollow = false;

  /// What the form held when it opened, in the shape [_collect] produces.
  ///
  /// A save sends only the fields that differ from this. Sending everything
  /// rewrote every column of the row on each save, so anything the form
  /// reads imperfectly — or a change someone else made in the meantime —
  /// was overwritten by a person who only fixed a typo in the title.
  late final Map<String, dynamic> _baseline;

  /// The article's own banners — top, middle, end (00087).
  late final ArticleBannerControllers _banners;

  /// "בקצרה", the poll, and the businesses the story shows a card of (00097).
  late final ArticleKeyPoints _keyPoints;
  late final ArticlePollController _poll;

  /// The story's businesses, id to name. [_originalBusinesses] as the
  /// categories': null until read, and then the save moves nothing.
  Set<String>? _originalBusinesses;
  Map<String, String> _businesses = {};
  bool _businessesFailed = false;

  bool get _isEditing => widget.article != null;

  @override
  void initState() {
    super.initState();
    final a = widget.article;

    _title = TextEditingController(text: a?['title'] as String? ?? '');
    _subtitle = TextEditingController(text: a?['subtitle'] as String? ?? '');
    _slug = TextEditingController(text: a?['slug'] as String? ?? '');
    _body = TextEditingController(text: a?['body'] as String? ?? '');
    _excerpt = TextEditingController(text: a?['excerpt'] as String? ?? '');
    _coverImageUrl = TextEditingController(
      text: a?['cover_image_url'] as String? ?? '',
    );
    _source = TextEditingController(text: a?['source'] as String? ?? '');
    _credit = TextEditingController(text: a?['credit'] as String? ?? '');

    _seoTitle = TextEditingController(text: a?['seo_title'] as String? ?? '');
    _metaDesc = TextEditingController(
      text: a?['meta_description'] as String? ?? '',
    );
    _metaKeywords = TextEditingController(
      text: a?['meta_keywords'] as String? ?? '',
    );
    _focusKeyword = TextEditingController(
      text: a?['focus_keyword'] as String? ?? '',
    );
    _ogTitle = TextEditingController(text: a?['og_title'] as String? ?? '');
    _ogDesc = TextEditingController(
      text: a?['og_description'] as String? ?? '',
    );
    _canonical = TextEditingController(text: a?['canonical_url'] as String? ?? '');

    _status = a?['status'] as String? ?? 'draft';
    _isBreaking = a?['is_breaking'] as bool? ?? false;
    _isFeatured = a?['is_featured'] as bool? ?? false;
    _isPinned = a?['is_pinned'] as bool? ?? false;
    _isSponsored = a?['is_sponsored'] as bool? ?? false;
    _isMembersOnly = a?['is_members_only'] as bool? ?? false;
    _notifyOnPublish = a == null || (a['notify_on_publish'] as bool? ?? false);
    _noindex = a?['noindex'] as bool? ?? false;
    _nofollow = a?['nofollow'] as bool? ?? false;

    _publishedAt = israelFromStored(a?['published_at'] as String? ?? '');
    _banners = ArticleBannerControllers(a?['banners']);
    _authorId = a?['author_id'] as String?;
    _keyPoints = ArticleKeyPoints(a?['key_points']);
    _poll = ArticlePollController(a?['poll']);

    _baseline = _collect();

    _coverImageUrl.addListener(_onCoverChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureCover());

    if (_isEditing) {
      _loadCategories();
      _loadBusinesses();
    } else {
      _originalCategoryIds = {};
      _originalBusinesses = {};
    }
  }

  /// Reads the article's category links from the table.
  ///
  /// The editor used to start with none selected whatever the article was
  /// filed under, and saving then removed them all.
  Future<void> _loadCategories() async {
    setState(() => _categoriesFailed = false);
    try {
      final ids = await ref
          .read(adminArticleListProvider.notifier)
          .categoryIdsOf(widget.article!['id'] as String);
      if (!mounted) return;
      setState(() {
        _originalCategoryIds = ids;
        _categoryIds = {...ids};
      });
    } catch (_) {
      if (mounted) setState(() => _categoriesFailed = true);
    }
  }

  Future<void> _loadBusinesses() async {
    setState(() => _businessesFailed = false);
    try {
      final found = await ref
          .read(adminArticleListProvider.notifier)
          .businessesOf(widget.article!['id'] as String);
      if (!mounted) return;
      setState(() {
        _originalBusinesses = found.keys.toSet();
        _businesses = {...found};
      });
    } catch (_) {
      if (mounted) setState(() => _businessesFailed = true);
    }
  }

  void _onCoverChanged() {
    _measureTimer?.cancel();
    _measureTimer = Timer(const Duration(milliseconds: 500), _measureCover);
  }

  Future<void> _measureCover() async {
    if (!mounted) return;
    final url = _coverImageUrl.text.trim();
    if (url == _measuredUrl && !_measuring) return;
    _measuredUrl = url;
    if (url.isEmpty) {
      setState(() => _coverSize = null);
      return;
    }
    setState(() {
      _measuring = true;
      _coverSize = null;
    });
    final size = await measureImage(url);
    // A newer picture may have been chosen meanwhile: its own measure wins.
    if (!mounted || _measuredUrl != url) return;
    setState(() {
      _coverSize = size;
      _measuring = false;
    });
  }

  @override
  void dispose() {
    _keyPoints.dispose();
    _poll.dispose();
    _measureTimer?.cancel();
    _coverImageUrl.removeListener(_onCoverChanged);
    _title.dispose();
    _subtitle.dispose();
    _slug.dispose();
    _body.dispose();
    _excerpt.dispose();
    _coverImageUrl.dispose();
    _source.dispose();
    _credit.dispose();
    _seoTitle.dispose();
    _metaDesc.dispose();
    _metaKeywords.dispose();
    _focusKeyword.dispose();
    _ogTitle.dispose();
    _ogDesc.dispose();
    _canonical.dispose();
    _banners.dispose();
    super.dispose();
  }

  /// Saving waits for the categories to load, so it cannot compare against a
  /// set it has not read yet. If they could not be read, it saves without
  /// touching them.
  bool get _canSave =>
      !_saving && (_originalCategoryIds != null || _categoriesFailed);

  @override
  Widget build(BuildContext context) {
    final k = AdminKit.of(context);
    return Form(
      key: _formKey,
      child: AdminEditorPage(
        title: _isEditing ? tr('עריכת כתבה', 'Edit article') : tr('כתבה חדשה', 'New article'),
        status: _isEditing ? _StatusPill(_status) : null,
        onClose: () => Navigator.pop(context),
        actions: [
          if (_status == 'draft')
            AdminButton.secondary(
              label: tr('שמירת טיוטה', 'Save draft'),
              onPressed: _canSave ? () => _save(asDraft: true) : null,
            ),
          AdminButton(
            label: _isEditing ? tr('שמירה', 'Save') : tr('יצירת כתבה', 'Create article'),
            icon: Icons.check,
            busy: _saving,
            onPressed: _canSave ? () => _save() : null,
          ),
        ],
        main: [
          AdminCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _title,
                  validator: (v) => v == null || v.trim().isEmpty ? tr('שדה חובה', 'Required field') : null,
                  style: k.title.copyWith(fontSize: 26),
                  maxLines: null,
                  decoration: InputDecoration(
                    hintText: tr('כותרת הכתבה', 'Article title'),
                    hintStyle: k.title.copyWith(fontSize: 26, color: k.muted),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    filled: false,
                    isDense: true,
                  ),
                  onChanged: (v) {
                    // A new article's address follows its title until it is
                    // edited by hand.
                    if (!_isEditing && !_slugTouched) _slug.text = _slugOf(v);
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _subtitle,
                  style: k.body.copyWith(fontSize: 16, color: k.inkSoft),
                  maxLines: null,
                  decoration: InputDecoration(
                    hintText: tr('כותרת משנה (לא חובה)', 'Subtitle (optional)'),
                    hintStyle: k.body.copyWith(fontSize: 16, color: k.muted),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    filled: false,
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          AdminCard(
            title: tr('תוכן הכתבה', 'Article text'),
            subtitle: tr('הדגשה, כותרות, רשימות, קישורים ותמונות בתוך הטקסט', 'Bold, headings, lists, links and pictures inside the text'),
            child: FormField<String>(
              validator: (_) => _body.text.trim().isEmpty ? tr('שדה חובה', 'Required field') : null,
              builder: (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdminRichEditor(
                    initialHtml: _body.text,
                    imageFolder: 'articles/body',
                    onChanged: (html) {
                      _body.text = html;
                      field.didChange(html);
                    },
                  ),
                  if (field.hasError) ...[
                    const SizedBox(height: 6),
                    Text(field.errorText!, style: k.hint.copyWith(color: k.danger)),
                  ],
                ],
              ),
            ),
          ),
          AdminCard(
            title: tr('תקציר', 'Summary'),
            subtitle: tr('מופיע בכרטיס הכתבה ובשיתוף', 'Shown on the article card and when shared'),
            child: TextFormField(
              controller: _excerpt,
              maxLines: 3,
              minLines: 2,
              style: k.body,
              decoration: k.input(hint: tr('שניים–שלושה משפטים על הכתבה', 'Two or three sentences about the article')),
            ),
          ),
          AdminCard(
            title: tr('בקצרה', 'In short'),
            subtitle: tr('עד שלוש נקודות קצרות בתיבה מתחת לכותרת. בלי נקודות אין תיבה.', 'Up to three short points in a box under the headline. No points, no box.'),
            child: ArticleKeyPointsFields(controller: _keyPoints),
          ),
          AdminCard(
            title: tr('עסקים בכתבה', 'Businesses in the story'),
            subtitle: tr('לכל עסק יוצג בתוך הכתבה כרטיס עם הלוגו, השם וקישור לעמוד שלו.', 'Each gets a card inside the story with its logo, name and a link to its page.'),
            child: ArticleBusinessesField(
              businesses: _businesses,
              loading: _originalBusinesses == null && !_businessesFailed,
              onRetry: _businessesFailed ? _loadBusinesses : null,
              onChanged: (b) => setState(() => _businesses = b),
            ),
          ),
          AdminCard(
            title: tr('סקר', 'Poll'),
            subtitle: tr('לא חובה. שאלה אחת ו־2 עד 4 תשובות, בסוף הכתבה. התוצאות מוצגות אחרי ההצבעה.', 'Optional. One question and 2 to 4 answers, at the end of the story. Results show after voting.'),
            child: ArticlePollFields(controller: _poll, articleId: widget.article?['id'] as String?),
          ),
          AdminCard(
            title: tr('תצוגה מקדימה', 'Preview'),
            subtitle: tr('כפי שהאתר יציג את הכתבה', 'As the site will show the article'),
            collapsible: true,
            initiallyOpen: false,
            child: _buildPreview(),
          ),
        ],
        side: [
          AdminCard(
            title: tr('פרסום', 'Publishing'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(tr('סטטוס', 'Status'), style: k.label),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: k.input(),
                  style: k.body,
                  items: [
                    for (final (value, label) in [
                      ('draft', tr('טיוטה', 'Draft')),
                      ('published', tr('פורסם', 'Published')),
                      // Published on its own at the date below (00094).
                      ('scheduled', tr('מתוזמן', 'Scheduled')),
                      ('archived', tr('ארכיון', 'Archive')),
                      // Only offered to an article already there; the trash
                      // screen is where articles are sent to it.
                      if (_baseline['status'] == 'trash') ('trash', tr('פח', 'Trash')),
                    ])
                      DropdownMenuItem(value: value, child: Text(label)),
                  ],
                  onChanged: (v) => setState(() => _status = v!),
                ),
                const SizedBox(height: 14),
                Text(tr('תאריך פרסום', 'Publication date'), style: k.label),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _pickPublishedAt,
                  borderRadius: BorderRadius.circular(10),
                  child: InputDecorator(
                    decoration: k.input(suffix: Icon(Icons.edit_calendar_outlined, size: 18, color: k.inkSoft)),
                    child: Text(
                      _publishedAt == null ? tr('ייקבע בפרסום הראשון', 'Set at first publication') : _formatDateTime(_publishedAt!),
                      style: _publishedAt == null ? k.hint : k.body,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _status == 'scheduled'
                      ? tr('הכתבה תתפרסם מעצמה בתאריך ובשעה האלה (שעון ישראל).', 'The article publishes itself at this date and time (Israel time).')
                      : tr('נקבע בפרסום הראשון ונשאר קבוע, אלא אם משנים אותו כאן.', 'Set at first publication and kept, unless changed here.'),
                  style: k.hint.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 8),
                AdminSwitchRow(
                  label: tr('לשלוח התראה בפרסום', 'Send a notification when published'),
                  value: _notifyOnPublish,
                  onChanged: (v) => setState(() => _notifyOnPublish = v),
                ),
                if (_isEditing) ...[
                  const SizedBox(height: 6),
                  Text(tr('${widget.article?['view_count'] ?? 0} צפיות', '${widget.article?['view_count'] ?? 0} views'), style: k.hint),
                ],
              ],
            ),
          ),
          AdminCard(title: tr('קטגוריות', 'Categories'), child: _buildCategoryPicker()),
          AdminCard(
            title: tr('תמונה ראשית', 'Main image'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ImageUploadField(
                  label: tr('תמונת כריכה', 'Cover image'),
                  controller: _coverImageUrl,
                  folder: 'articles/cover',
                ),
                _coverNote(k),
              ],
            ),
          ),
          AdminCard(
            title: tr('באנרים בכתבה', 'Banners in the article'),
            subtitle: tr('ראש, אמצע וסוף הכתבה באתר', 'Top, middle and end of the article on the site'),
            collapsible: true,
            initiallyOpen: false,
            child: ArticleBannerFields(
              controllers: _banners,
              hint: tr('מקום שנשאר ריק מציג את באנר ברירת המחדל (כתבות ← באנרים לכל הכתבות).',
                  'An empty slot shows the default banner (Articles → Banners for all articles).'),
            ),
          ),
          AdminCard(
            title: tr('תצוגה באתר', 'On the site'),
            child: Column(
              children: [
                AdminSwitchRow(label: tr('חדשות בזק', 'Breaking news'), value: _isBreaking, onChanged: (v) => setState(() => _isBreaking = v)),
                AdminSwitchRow(label: tr('מומלץ', 'Recommended'), value: _isFeatured, onChanged: (v) => setState(() => _isFeatured = v)),
                AdminSwitchRow(label: tr('נעוץ', 'Pinned'), value: _isPinned, onChanged: (v) => setState(() => _isPinned = v)),
                AdminSwitchRow(label: tr('ממומן', 'Sponsored'), value: _isSponsored, onChanged: (v) => setState(() => _isSponsored = v)),
                AdminSwitchRow(label: tr('לחברים בלבד', 'Members only'), value: _isMembersOnly, onChanged: (v) => setState(() => _isMembersOnly = v)),
              ],
            ),
          ),
          AdminCard(
            title: tr('כותב, מקור וקרדיט', 'Author, source and credit'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildAuthorPicker(k),
                const SizedBox(height: 16),
                AdminField(label: tr('מקור', 'Source'), controller: _source),
                // `credit` is the picture's credit, which the site prints on
                // the picture; the byline is the author above (10 Dec).
                AdminField(
                  label: tr('קרדיט תמונה', 'Photo credit'),
                  controller: _credit,
                  hint: tr('למשל: צילום: שם הצלם', 'e.g. Photo: the photographer'),
                  helper: tr('מוצג על התמונה באתר. את הכותב בוחרים למעלה.', 'Shown on the picture on the site. The author is chosen above.'),
                ),
              ],
            ),
          ),
          AdminCard(
            title: 'SEO',
            subtitle: tr('כתובת, תיאור לגוגל ולשיתוף', 'Address, description for Google and sharing'),
            collapsible: true,
            initiallyOpen: false,
            child: Column(
              children: [
                AdminField(
                  label: tr('כתובת (slug) *', 'Address (slug) *'),
                  controller: _slug,
                  textDirection: TextDirection.ltr,
                  validator: (v) => v == null || v.isEmpty ? tr('שדה חובה', 'Required field') : null,
                  onChanged: (_) => _slugTouched = true,
                ),
                AdminSeoPreview(
                  listenTo: Listenable.merge([_title, _slug, _seoTitle, _metaDesc, _focusKeyword, _excerpt, _body]),
                  read: () => (
                    title: _seoTitle.text.trim().isNotEmpty ? _seoTitle.text.trim() : _title.text.trim() + seoTitleSuffix,
                    ownTitle: _seoTitle.text.trim().isNotEmpty,
                    description: _metaDesc.text.trim().isNotEmpty
                        ? _metaDesc.text.trim()
                        : seoPlain(_excerpt.text.trim().isNotEmpty ? _excerpt.text : _body.text, 160),
                    ownDescription: _metaDesc.text.trim().isNotEmpty,
                    path: '/news/${_slug.text.trim()}/',
                    keyword: _focusKeyword.text,
                    text: seoPlain(_body.text),
                  ),
                ),
                AdminField(label: 'SEO Title', controller: _seoTitle),
                AdminField(label: 'Meta Description', controller: _metaDesc, maxLines: 3),
                AdminField(label: 'Meta Keywords', controller: _metaKeywords),
                AdminField(label: 'Focus Keyword', controller: _focusKeyword),
                AdminField(label: 'OG Title', controller: _ogTitle),
                AdminField(label: 'OG Description', controller: _ogDesc, maxLines: 3),
                AdminField(
                  label: tr('כתובת קנונית', 'Canonical URL'),
                  controller: _canonical,
                  textDirection: TextDirection.ltr,
                  helper: tr('ריק — כתובת העמוד עצמו. רק כשהעמוד מעתיק עמוד אחר, הקישור המלא אליו.', "Empty — the page's own address. Only when this page copies another: the full link to that one."),
                  validator: (v) => (v ?? '').trim().isEmpty || RegExp(r'^https?://').hasMatch(v!.trim()) ? null : tr('קישור מלא, מתחיל ב-https://', 'A full link, starting with https://'),
                ),
                AdminSwitchRow(label: 'Noindex', value: _noindex, onChanged: (v) => setState(() => _noindex = v)),
                AdminSwitchRow(label: 'Nofollow', value: _nofollow, onChanged: (v) => setState(() => _nofollow = v)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Typed by hand once, the address is left alone.
  bool _slugTouched = false;

  /// An address from a title: Latin letters and digits kept, the rest as
  /// dashes; a Hebrew title gives a dated one, which the person can change.
  static String _slugOf(String title) {
    final latin = title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    if (latin.length >= 3) return latin;
    final now = DateTime.now();
    return 'article-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.millisecondsSinceEpoch % 100000}';
  }

  /// Several categories, not one: 70 of the articles are filed under two or
  /// three, and a single-choice picker could only ever lose the others.
  /// Who wrote it. Empty is the newsroom — "מערכת מודיעין בשבילך", the
  /// default — so an article saved before authors existed stays as it was.
  /// A hidden author an article already names stays in the list, marked.
  Widget _buildAuthorPicker(AdminKit k) {
    final authors = ref.watch(adminAuthorsProvider);
    final list = authors.valueOrNull ?? const <Map<String, dynamic>>[];
    final newsroom = list.where((a) => a['is_default'] == true).firstOrNull;
    final others = [
      for (final a in list)
        if (a['is_default'] != true && (a['is_active'] == true || a['id'] == _authorId)) a,
    ];
    // An author not in the list (still loading, or the read failed) is kept
    // as it is rather than shown as the newsroom and saved over.
    final known = _authorId == null || others.any((a) => a['id'] == _authorId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tr('כותב', 'Author'), style: k.label),
        const SizedBox(height: 6),
        if (authors.isLoading)
          const LinearProgressIndicator(minHeight: 2)
        else if (authors.hasError || !known)
          Text(
            tr('לא ניתן לטעון את רשימת הכותבים. הכותב לא ישתנה.', 'Could not load the authors. The author will not change.'),
            style: k.hint.copyWith(fontSize: 12),
          )
        else
          DropdownButtonFormField<String?>(
            initialValue: _authorId,
            decoration: k.input(),
            style: k.body,
            isExpanded: true,
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text('${newsroom?['name'] ?? 'מערכת מודיעין בשבילך'} ${tr('(ברירת מחדל)', '(default)')}'),
              ),
              for (final a in others)
                DropdownMenuItem<String?>(
                  value: a['id'] as String,
                  child: Text(a['is_active'] == true ? a['name'] as String : '${a['name']} ${tr('(מוסתר)', '(hidden)')}'),
                ),
            ],
            onChanged: (v) => setState(() => _authorId = v),
          ),
        const SizedBox(height: 4),
        Text(
          tr('מוצג מתחת לכותרת ומקשר לעמוד הכותב. כותבים מוסיפים בכתבות ← כותבים.', 'Shown under the headline, linking to the author\'s page. Add authors in Articles → Authors.'),
          style: k.hint.copyWith(fontSize: 12),
        ),
      ],
    );
  }

  /// Under the main picture: its size once measured, and a warning when it
  /// is narrower than Discover's 1200 px (the client, 10 Dec).
  Widget _coverNote(AdminKit k) {
    if (_coverImageUrl.text.trim().isEmpty) return const SizedBox.shrink();
    final size = _coverSize;
    if (_measuring) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(tr('בודק את גודל התמונה…', 'Checking the picture\'s size…'), style: k.hint.copyWith(fontSize: 12)),
      );
    }
    if (size == null) return const SizedBox.shrink();
    final w = size.width.round(), h = size.height.round();
    if (w >= discoverMinWidth) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text('$w × $h px', style: k.hint.copyWith(fontSize: 12)),
      );
    }
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: k.warning.withValues(alpha: 0.08),
        border: Border.all(color: k.warning.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: k.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr(
                'התמונה ברוחב $w פיקסלים. Google Discover מציג כתבה בגדול רק עם תמונה ברוחב $discoverMinWidth פיקסלים לפחות — כדאי להעלות תמונה גדולה יותר.',
                'The picture is $w pixels wide. Google Discover shows a story large only with a picture at least $discoverMinWidth pixels wide — upload a larger one if you can.',
              ),
              style: k.body.copyWith(fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPicker() {
    final label = Text(
      tr('קטגוריות', 'Categories'),
      style: TextStyle(
        fontFamily: AppFonts.rubik,
        fontSize: 12,
        color: AppColors.adminTextMedium,
      ),
    );

    if (_categoriesFailed) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label,
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr('לא ניתן לטעון את הקטגוריות של הכתבה. שמירה לא תשנה אותן.', 'Could not load the article\'s categories. Saving will not change them.'),
                    style: TextStyle(
                      fontFamily: AppFonts.rubik,
                      fontSize: 12,
                      color: AppColors.error,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _loadCategories,
                  child: Text(
                    tr('נסה שוב', 'Try again'),
                    style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final categories = ref.watch(articleCategoriesProvider);
    if (_originalCategoryIds == null || categories.isLoading) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label,
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
        ),
      );
    }

    final cats = categories.valueOrNull ?? const <Map<String, dynamic>>[];
    final known = {for (final c in cats) c['id'] as String};
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          const SizedBox(height: 6),
          if (categories.hasError)
            Text(
              tr('לא ניתן לטעון את רשימת הקטגוריות.', 'Could not load the category list.'),
              style: TextStyle(
                fontFamily: AppFonts.rubik,
                fontSize: 12,
                color: AppColors.error,
              ),
            ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final c in cats)
                if (c['is_active'] == true ||
                    _categoryIds.contains(c['id'] as String))
                  _toggle(
                    c['is_active'] == true
                        ? c['name'] as String
                        : tr('${c['name']} (לא פעילה)', '${c['name']} (inactive)'),
                    _categoryIds.contains(c['id'] as String),
                    (v) => setState(() {
                      final id = c['id'] as String;
                      v ? _categoryIds.add(id) : _categoryIds.remove(id);
                    }),
                  ),
              // A link to a category this list does not know — kept, and
              // shown, so that it is not removed without anyone seeing it.
              for (final id in _categoryIds.where((id) => !known.contains(id)))
                _toggle(
                  tr('קטגוריה לא מוכרת', 'Unknown category'),
                  true,
                  (v) => setState(() => _categoryIds.remove(id)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickPublishedAt() async {
    final now = israelNow();
    final initial = _publishedAt ?? now;
    final date = await showDatePicker(
      locale: adminLocale,
      context: context,
      initialDate: initial.isAfter(now) && _status != 'scheduled' ? now : initial,
      firstDate: DateTime(2000),
      // A future date only for a scheduled article, which is published at
      // it; on a published one it would put it at the top of the feed dated
      // tomorrow.
      lastDate: _status == 'scheduled' ? now.add(const Duration(days: 365)) : now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      builder: (ctx, child) => Localizations.override(
        context: ctx,
        locale: adminLocale,
        child: child,
      ),
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (!mounted) return;
    final t = time ?? TimeOfDay.fromDateTime(initial);
    setState(() {
      _publishedAt = DateTime(
        date.year,
        date.month,
        date.day,
        t.hour,
        t.minute,
      );
      _publishedAtChanged = true;
    });
  }

  static String _formatDateTime(DateTime d) =>
      '${d.day}/${d.month}/${d.year} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  /// The body read the way the website reads it — the same parser — so a
  /// broken tag or a photo that will not load shows here before it shows on
  /// the site. Read-only; the text box on the first tab is what is saved.
  Widget _buildPreview() {
    return ListenableBuilder(
      listenable: Listenable.merge([_title, _subtitle, _coverImageUrl, _body]),
      builder: (context, _) {
        final blocks = parseArticleBody(_body.text);
        final cover = _coverImageUrl.text.trim();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                tr('תצוגה מקדימה של התוכן כפי שהאתר קורא אותו. העיצוב המלא '
                'מופיע בעמוד הכתבה באתר.', 'A preview of the content as the site reads it. The full design is on the article page on the site.'),
                style: TextStyle(
                  fontFamily: AppFonts.rubik,
                  fontSize: 12,
                  color: AppColors.grayText,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _title.text,
              style: TextStyle(
                fontFamily: AppFonts.rubik,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
            if (_subtitle.text.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                _subtitle.text,
                style: TextStyle(
                  fontFamily: AppFonts.rubik,
                  fontSize: 15,
                  color: AppColors.grayText,
                ),
              ),
            ],
            if (cover.isNotEmpty) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _previewImage(cover, height: 260),
              ),
            ],
            const SizedBox(height: 18),
            if (blocks.isEmpty)
              Text(
                tr('אין תוכן', 'No content'),
                style: TextStyle(
                  fontFamily: AppFonts.rubik,
                  fontSize: 13,
                  color: AppColors.grayLight,
                ),
              ),
            for (final (i, block) in blocks.indexed) ...[
              if (i > 0)
                SizedBox(
                  height:
                      block.kind == ArticleBlockKind.listItem &&
                          blocks[i - 1].kind == ArticleBlockKind.listItem
                      ? 6
                      : 16,
                ),
              _previewBlock(block),
            ],
          ],
        );
      },
    );
  }

  Widget _previewBlock(ArticleBlock block) {
    final spans = TextSpan(
      children: [
        for (final s in block.spans)
          TextSpan(
            text: s.text,
            style: TextStyle(
              fontWeight: s.bold ? FontWeight.w600 : null,
              fontStyle: s.italic ? FontStyle.italic : null,
              color: s.href != null ? AppColors.midBlue : null,
              decoration: s.href != null ? TextDecoration.underline : null,
            ),
          ),
      ],
    );
    final base = TextStyle(
      fontFamily: AppFonts.rubik,
      fontSize: 15,
      height: 1.6,
      color: AppColors.adminTextDark,
    );
    return switch (block.kind) {
      ArticleBlockKind.heading => Text.rich(
        spans,
        style: base.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.navy,
        ),
      ),
      ArticleBlockKind.listItem => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('•  ', style: base),
          Expanded(child: Text.rich(spans, style: base)),
        ],
      ),
      ArticleBlockKind.image => Align(
        alignment: AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 516),
          child: _previewImage(block.src ?? ''),
        ),
      ),
      ArticleBlockKind.paragraph => Text.rich(spans, style: base),
    };
  }

  /// Photos in the imported stories sit on the old WordPress site, which
  /// sends no CORS headers; letting the browser draw them is what the
  /// article page does too.
  Widget _previewImage(String url, {double? height}) {
    return Image.network(
      url,
      height: height,
      width: height == null ? null : double.infinity,
      fit: BoxFit.cover,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      errorBuilder: (_, _, _) => Container(
        height: 60,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          tr('התמונה לא נטענה: $url', 'The image did not load: $url'),
          style: TextStyle(
            fontFamily: AppFonts.rubik,
            fontSize: 11,
            color: AppColors.grayLight,
          ),
          overflow: TextOverflow.ellipsis,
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

  /// Every column the form edits, as the form currently holds it.
  Map<String, dynamic> _collect({bool asDraft = false}) {
    String? text(TextEditingController c) => c.text.isEmpty ? null : c.text;
    return <String, dynamic>{
      'title': _title.text,
      'subtitle': text(_subtitle),
      'slug': _slug.text,
      'body': _body.text,
      'excerpt': text(_excerpt),
      'source': text(_source),
      'credit': text(_credit),
      'author_id': _authorId,
      'cover_image_url': text(_coverImageUrl),
      'status': asDraft ? 'draft' : _status,
      'is_breaking': _isBreaking,
      'is_featured': _isFeatured,
      'is_pinned': _isPinned,
      'is_sponsored': _isSponsored,
      'is_members_only': _isMembersOnly,
      'notify_on_publish': _notifyOnPublish,
      'seo_title': text(_seoTitle),
      'meta_description': text(_metaDesc),
      'meta_keywords': text(_metaKeywords),
      'focus_keyword': text(_focusKeyword),
      'og_title': text(_ogTitle),
      'og_description': text(_ogDesc),
      'canonical_url': _canonical.text.trim().isEmpty ? null : _canonical.text.trim(),
      'noindex': _noindex,
      'nofollow': _nofollow,
      'banners': _banners.toJson(),
      'key_points': _keyPoints.toList(),
      'poll': _poll.toJson(),
    };
  }

  /// Equal as saved: maps and lists (the banners) by their contents, which `==`
  /// does not compare — every save would otherwise rewrite them.
  static bool _same(Object? a, Object? b) =>
      a is Map || b is Map || a is List || b is List ? jsonEncode(a) == jsonEncode(b) : a == b;

  Future<void> _save({bool asDraft = false}) async {
    if (!_formKey.currentState!.validate()) return;
    if (_poll.problem case final problem?) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(problem), backgroundColor: AppColors.error),
      );
      return;
    }

    // A story goes live only with its main picture (the client, 10 Dec).
    // Only when it is being published: the 52 older stories without one
    // stay editable as they are.
    // A scheduled one too: it goes live later without anyone looking.
    final publishing = !asDraft && (_status == 'published' || _status == 'scheduled') && _baseline['status'] != _status;
    if (publishing && _coverImageUrl.text.trim().isEmpty) {
      _noImage(context);
      return;
    }
    final now = israelNow();
    final scheduling = !asDraft && _status == 'scheduled';
    if (scheduling && (_publishedAt == null || !_publishedAt!.isAfter(now))) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('כדי לתזמן כתבה, בחרו תאריך ושעה עתידיים בשדה "תאריך פרסום".',
              'To schedule an article, choose a future date and time under "Publication date".')),
        ),
      );
      return;
    }

    final fields = _collect(asDraft: asDraft);
    if (scheduling || (_publishedAtChanged && _publishedAt != null)) {
      fields['published_at'] = israelToStored(_publishedAt!);
    }
    // Published by hand before its time (a scheduled one set to published):
    // it is out now, so it is dated now rather than in the future.
    if (!asDraft && _status == 'published' && _publishedAt != null && _publishedAt!.isAfter(now)) {
      fields['published_at'] = israelToStored(now);
    }

    // Null when the links could not be read: then they are not touched.
    final original = _originalCategoryIds;
    final added = original == null
        ? <String>{}
        : _categoryIds.difference(original);
    final removed = original == null
        ? <String>{}
        : original.difference(_categoryIds);
    final mentioned = _businesses.keys.toSet();
    final had = _originalBusinesses;
    final addedBusinesses = had == null ? <String>{} : mentioned.difference(had);
    final removedBusinesses = had == null ? <String>{} : had.difference(mentioned);

    final changed = _isEditing
        ? {
            for (final e in fields.entries)
              if (!_baseline.containsKey(e.key) || !_same(_baseline[e.key], e.value))
                e.key: e.value,
          }
        // Left out of a new story when empty, so one can still be created on
        // a database that has not had 00097.
        : {
            for (final e in fields.entries)
              if (!(e.key == 'key_points' && (e.value as List).isEmpty) && !(e.key == 'poll' && e.value == null))
                e.key: e.value,
          };

    if (_isEditing && changed.isEmpty && added.isEmpty && removed.isEmpty && addedBusinesses.isEmpty && removedBusinesses.isEmpty) {
      Navigator.pop(context);
      return;
    }

    setState(() => _saving = true);
    try {
      final notifier = ref.read(adminArticleListProvider.notifier);
      if (_isEditing) {
        await notifier.updateArticle(
          widget.article!['id'] as String,
          changed,
          addCategories: added,
          removeCategories: removed,
          addBusinesses: addedBusinesses,
          removeBusinesses: removedBusinesses,
        );
      } else {
        await notifier.createArticle(changed, categoryIds: _categoryIds, businessIds: mentioned);
      }
      // The picture's size, for the site's share tags and feed.
      final size = _coverSize;
      if (size != null && _measuredUrl.isNotEmpty && _measuredUrl == _coverImageUrl.text.trim()) {
        await recordImageSize(_measuredUrl, size);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_lacksNewColumns(e)
                ? tr('„בקצרה" והסקר יישמרו רק אחרי עדכון מסד הנתונים (00097). נקו אותם כדי לשמור את שאר הכתבה.',
                    '"In short" and the poll need the database update (00097). Clear them to save the rest of the article.')
                : tr('שגיאה: $e', 'Error: $e')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Whether the save failed because 00097 has not run: the API names the
  /// column it does not know.
  static bool _lacksNewColumns(Object e) =>
      e is PostgrestException && (e.code == 'PGRST204' || e.code == '42703')
      && RegExp(r'\b(key_points|poll)\b').hasMatch(e.message);
}

/// Publishing is refused without a main picture (the client, 10 Dec), and
/// said so plainly.
void _noImage(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(tr(
        'אי אפשר לפרסם כתבה בלי תמונה ראשית. הוסיפו תמונה ב"תמונה ראשית" ושמרו.',
        'An article cannot be published without a main image. Add one under "Main image" and save.',
      )),
      backgroundColor: AppColors.error,
    ),
  );
}

// ─── Default banners ───

/// The banners every article shows in a slot it leaves empty — its top,
/// middle and end (00087) — kept as `article_banners` in app_settings.
class _ArticleBannerDefaultsPage extends StatefulWidget {
  const _ArticleBannerDefaultsPage();

  @override
  State<_ArticleBannerDefaultsPage> createState() => _ArticleBannerDefaultsPageState();
}

class _ArticleBannerDefaultsPageState extends State<_ArticleBannerDefaultsPage> {
  static const _key = 'article_banners';
  final _formKey = GlobalKey<FormState>();
  ArticleBannerControllers? _banners;
  Object? _loadError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final row = await SupabaseConfig.client.from('app_settings').select('value').eq('key', _key).maybeSingle();
      if (mounted) setState(() => _banners = ArticleBannerControllers(row?['value']));
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  @override
  void dispose() {
    _banners?.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final banners = _banners;
    if (banners == null || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      // An empty object rather than no row: "no defaults" is a choice made.
      await SupabaseConfig.client.from('app_settings').upsert(
        {'key': _key, 'value': banners.toJson() ?? <String, dynamic>{}},
        onConflict: 'key',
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
    final banners = _banners;
    return Form(
      key: _formKey,
      child: AdminEditorPage(
        title: tr('באנרים לכל הכתבות', 'Banners for all articles'),
        onClose: () => Navigator.pop(context),
        actions: [
          AdminButton(
            label: tr('שמירה', 'Save'),
            icon: Icons.check,
            busy: _saving,
            onPressed: banners == null ? null : _save,
          ),
        ],
        main: [
          AdminCard(
            title: tr('ראש, אמצע וסוף הכתבה', 'Top, middle and end of the article'),
            child: banners != null
                ? ArticleBannerFields(
                    controllers: banners,
                    hint: tr('אלה מוצגים בכל כתבה שאין לה באנר משלה באותו מקום. מקום שנשאר ריק כאן לא מציג כלום.',
                        'These show on every article without its own banner in that place. A place left empty here shows nothing.'),
                  )
                : _loadError != null
                    ? Text(tr('הטעינה נכשלה: $_loadError', 'Could not load: $_loadError'))
                    : const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
          ),
        ],
        side: [
          AdminCard(
            title: tr('איך זה עובד', 'How it works'),
            child: Text(
              tr('לכל כתבה אפשר לתת באנרים משלה (בעריכת הכתבה ← "באנרים בכתבה"). כתבה בלי באנר משלה מציגה את הבאנר מכאן. השינוי מופיע באתר תוך כ-2 דקות.',
                  'Each article can have its own banners (edit the article → "Banners in the article"). An article without its own shows the banner set here. Changes appear on the site within about 2 minutes.'),
              style: AdminKit.of(context).body,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Shared Widgets ───

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill(this.status);

  @override
  Widget build(BuildContext context) {
    final k = AdminKit.of(context);
    final (label, color) = switch (status) {
      'published' => (tr('פורסם', 'Published'), k.success),
      'scheduled' => (tr('מתוזמן', 'Scheduled'), k.warning),
      'draft' => (tr('טיוטה', 'Draft'), k.inkSoft),
      'archived' => (tr('ארכיון', 'Archive'), k.muted),
      'trash' => (tr('פח', 'Trash'), k.danger),
      _ => (status, k.muted),
    };
    return AdminPill(label, color);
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
