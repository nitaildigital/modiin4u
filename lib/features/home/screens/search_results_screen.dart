import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import '../../../core/theme/app_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/search_match.dart';
import '../../../shared/widgets/error_retry.dart';
import '../../../shared/widgets/network_photo.dart';
import '../../../shared/widgets/personaai_chat_button.dart';
import '../../../shared/widgets/skeleton.dart';
import '../providers/search_providers.dart';
import 'web_search_results_screen.dart';
import '../../../l10n/app_localizations.dart';

class SearchResultsScreen extends StatelessWidget {
  final String query;

  const SearchResultsScreen({super.key, required this.query});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 1100) {
          return WebSearchResultsContent(query: query);
        }
        return _PhoneSearch(query: query);
      },
    );
  }
}

/// The phone's search (the client, 30 Nov): results while someone types — a
/// few of each kind, with every result and the AI chat at the foot, above the
/// keyboard — then, on "All results" or the keyboard's search key, the whole
/// list. Opened with words (the Businesses tab, an address), it starts on the
/// whole list.
class _PhoneSearch extends ConsumerStatefulWidget {
  final String query;

  const _PhoneSearch({required this.query});

  @override
  ConsumerState<_PhoneSearch> createState() => _PhoneSearchState();
}

class _PhoneSearchState extends ConsumerState<_PhoneSearch> {
  late final _text = TextEditingController(text: widget.query);

  /// The words the results answer: the box's, once the typing pauses.
  late String _query = widget.query;

  /// The whole list, rather than the few shown while typing.
  late bool _all = widget.query.trim().isNotEmpty;
  Timer? _pause;

  /// The last answer, so that a redraw for the keyboard matches nothing anew.
  (SearchIndex, String, String)? _asked;
  SearchResults _answer = const SearchResults();

  @override
  void dispose() {
    _pause?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _typed(String value) {
    _pause?.cancel();
    setState(() => _all = false);
    _pause = Timer(const Duration(milliseconds: 100), () {
      if (mounted) setState(() => _query = value);
    });
  }

  /// Every result for what is in the box.
  void _showAll() {
    if (queryWords(_text.text).isEmpty) return;
    _pause?.cancel();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _query = _text.text;
      _all = true;
    });
  }

  void _clear() {
    _pause?.cancel();
    _text.clear();
    setState(() {
      _query = '';
      _all = false;
    });
  }

  /// The keyboard goes down first, so coming back shows the results.
  void _open(String route) {
    FocusManager.instance.primaryFocus?.unfocus();
    context.push(route);
  }

  void _ask() {
    FocusManager.instance.primaryFocus?.unfocus();
    openPersonaAiChat(context);
  }

  SearchResults _find(SearchIndex index) {
    // The language is part of the question: names are read in it.
    final asked = (index, _query, L.of(context).localeName);
    if (asked != _asked) {
      _asked = asked;
      _answer = index.find(_query);
    }
    return _answer;
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final data = ref.watch(searchDataProvider);
    final typed = _all ? queryWords(_query).isNotEmpty : longEnough(_query);
    final results = typed ? _find(data.index) : const SearchResults();
    // Nothing to show yet, and more on its way.
    final waiting = data.loading && (typed ? results.isEmpty : data.index.browse().isEmpty);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 64,
        titleSpacing: 0,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const BackButtonIcon(),
          onPressed: () => context.back(),
        ),
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: _field(l),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // A hairline that moves while a part is still being read.
            SizedBox(
              height: 2,
              child: data.loading && !waiting
                  ? const LinearProgressIndicator(minHeight: 2, color: AppColors.turquoise)
                  : const ColoredBox(color: AppColors.border, child: SizedBox.expand()),
            ),
            Expanded(
              child: waiting
                  ? const _SearchSkeleton()
                  : data.error != null && (typed ? results.isEmpty : data.index.browse().isEmpty)
                      // Not "nothing found": a part could not be read.
                      ? ErrorRetry(onRetry: () => retrySearch(ref))
                      : _list(l, data, results, typed),
            ),
            if (!_all) _foot(l, data, results, typed),
          ],
        ),
      ),
    );
  }

  Widget _field(L l) {
    const none = OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(50)), borderSide: BorderSide.none);
    return SizedBox(
      height: 46,
      child: TextField(
        controller: _text,
        autofocus: widget.query.isEmpty,
        onChanged: _typed,
        onSubmitted: (_) => _showAll(),
        textInputAction: TextInputAction.search,
        textAlignVertical: TextAlignVertical.center,
        style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 16, color: context.textPrimary),
        decoration: InputDecoration(
          hintText: l.searchPlaceholder,
          hintStyle: TextStyle(fontFamily: AppFonts.rubik, fontSize: 15, color: AppColors.grayMeta),
          filled: true,
          fillColor: AppColors.sectionBg,
          isDense: true,
          contentPadding: EdgeInsets.zero,
          border: none,
          enabledBorder: none,
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(50)),
            borderSide: BorderSide(color: AppColors.turquoise, width: 1.5),
          ),
          prefixIcon: const Icon(IconsaxPlusLinear.search_normal_1, size: 18, color: AppColors.grayMeta),
          suffixIcon: ValueListenableBuilder(
            valueListenable: _text,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: l.searchClear,
                    icon: const Icon(IconsaxPlusLinear.close_circle, size: 20, color: AppColors.grayMeta),
                    onPressed: _clear,
                  ),
          ),
        ),
      ),
    );
  }

  /// The categories offered, the results, or word that there are none.
  Widget _list(L l, SearchData data, SearchResults results, bool typed) {
    final nothing = typed && !data.loading && results.isEmpty;
    final browse = !typed || nothing ? data.index.browse() : const <CategoryHit>[];
    final few = _all ? results.groups : results.few;
    final rows = <Widget Function()>[
      if (data.error != null) () => _partly(l),
      if (nothing) () => _nothing(l),
      if (browse.isNotEmpty) ...[
        () => _heading(l.searchCategories),
        () => _chips(browse),
      ],
      if (typed && _all) ...[
        if (results.categories.isNotEmpty) () => _chips(results.categories),
        if (results.total > 0)
          () => Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
            child: Text(l.resultsCount(results.total),
                style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, color: AppColors.grayMeta)),
          ),
        for (final group in few)
          for (final hit in group.hits) () => _row(l, hit, kind: true),
        if (!data.loading) () => _askCard(l),
      ],
      if (typed && !_all) ...[
        if (results.categories.isNotEmpty) ...[
          () => _heading(l.searchCategories),
          for (final category in results.categories) () => _categoryRow(l, category),
        ],
        for (final group in few) ...[
          () => _heading(_plural(l, group.kind)),
          for (final hit in group.hits) () => _row(l, hit),
        ],
      ],
    ];
    return ListView.builder(
      // A new answer starts at its top.
      key: ValueKey((_query, _all)),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: 12),
      itemCount: rows.length,
      itemBuilder: (context, i) => rows[i](),
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 4),
    child: Semantics(
      header: true,
      child: Text(text,
          style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.grayText)),
    ),
  );

  Widget _partly(L l) => Container(
    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    padding: const EdgeInsetsDirectional.only(start: 14, end: 4),
    decoration: BoxDecoration(color: AppColors.sectionBg, borderRadius: BorderRadius.circular(12)),
    child: Row(
      children: [
        Expanded(
          child: Text(l.searchPartlyFailed, style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13, color: context.textPrimary)),
        ),
        TextButton(onPressed: () => retrySearch(ref), child: Text(l.tryAgain)),
      ],
    ),
  );

  Widget _nothing(L l) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
    child: Column(
      children: [
        Text(
          l.searchNothingFor(_query.trim()),
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 16, fontWeight: FontWeight.w600, color: context.textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          l.searchNothingHint,
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13, height: 1.45, color: AppColors.grayText),
        ),
      ],
    ),
  );

  Widget _chips(List<CategoryHit> categories) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final c in categories)
          Material(
            color: Colors.white,
            shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _open(c.route),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(c.name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 14, color: context.textPrimary)),
                    ),
                    const SizedBox(width: 8),
                    Text('${c.count}', style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, color: AppColors.grayMeta)),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );

  /// A name with the typed letters picked out.
  Widget _marked(String text) => Text.rich(
    TextSpan(
      children: [
        for (final part in highlight(text, _query))
          TextSpan(
            text: part.text,
            style: part.hit ? const TextStyle(fontWeight: FontWeight.w700, color: AppColors.midBlue) : null,
          ),
      ],
    ),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 15, fontWeight: FontWeight.w500, color: context.textPrimary),
  );

  Widget _categoryRow(L l, CategoryHit c) => InkWell(
    onTap: () => _open(c.route),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.midBlue.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(IconsaxPlusLinear.category, size: 22, color: AppColors.midBlue),
          ),
          const SizedBox(width: 12),
          Expanded(child: _marked(c.name)),
          const SizedBox(width: 8),
          Text(l.searchBusinessCount(c.count),
              style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, color: AppColors.grayMeta)),
        ],
      ),
    ),
  );

  /// One hit: its photo, name and line; in the whole list, its kind at the
  /// end.
  Widget _row(L l, SearchHit hit, {bool kind = false}) => InkWell(
    onTap: () => _open(hit.route),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          NetworkPhoto(
            url: hit.imageUrl,
            width: 44,
            height: 44,
            radius: BorderRadius.circular(12),
            gradient: [
              AppColors.turquoise.withValues(alpha: 0.10),
              AppColors.turquoise.withValues(alpha: 0.06),
            ],
            icon: hit.icon,
            iconSize: 22,
            iconColor: AppColors.turquoise,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _marked(hit.title),
                if (hit.subtitle.isNotEmpty)
                  Text(hit.subtitle,
                      maxLines: kind ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, color: AppColors.grayMeta)),
              ],
            ),
          ),
          if (kind) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.midBlue.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(_one(l, hit.kind),
                  style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 11, color: AppColors.midBlue)),
            ),
          ],
        ],
      ),
    ),
  );

  /// Under the whole list: the chat, for what the search did not turn up.
  Widget _askCard(L l) => Container(
    margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppColors.sectionBg, borderRadius: BorderRadius.circular(16)),
    child: Column(
      children: [
        Text(
          l.searchDidNotFind,
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 14, color: context.textPrimary),
        ),
        const SizedBox(height: 12),
        _AskAiButton(label: l.askTheAi, onTap: _ask),
      ],
    ),
  );

  /// Always in reach under the typing: every result, and the chat.
  Widget _foot(L l, SearchData data, SearchResults results, bool typed) {
    // No "all results" before there is a word, or where there are none.
    final all = typed && (data.loading || results.total > 0);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          if (all) ...[
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.midBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: const StadiumBorder(),
                ),
                onPressed: _showAll,
                icon: const Icon(IconsaxPlusLinear.search_normal_1, size: 18),
                label: Text(
                  // The count once everything has been read.
                  data.loading ? MaterialLocalizations.of(context).searchFieldLabel : l.searchAllResults(results.total),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _AskAiButton(label: l.askTheAi, onTap: _ask),
          ] else
            Expanded(child: _AskAiButton(label: l.askTheAi, onTap: _ask)),
        ],
      ),
    );
  }

  String _plural(L l, HitKind kind) => switch (kind) {
    HitKind.business => l.businesses,
    HitKind.event => l.events,
    HitKind.deal => l.deals,
    HitKind.listing => l.realEstate,
    HitKind.news => l.news,
  };

  String _one(L l, HitKind kind) => switch (kind) {
    HitKind.business => l.business,
    HitKind.event => l.event,
    HitKind.deal => l.localeName == 'he' ? 'הטבה' : 'Deal',
    HitKind.listing => l.realEstate,
    HitKind.news => l.news,
  };
}

/// The home bar's "Ask" gradient, as a button that opens the AI chat.
class _AskAiButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _AskAiButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // A Material of its own for the gradient: drawn on the page's, it lay
    // under the white footer, leaving white words on white.
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment(-0.5, -0.5),
              end: Alignment(0.8, 0.8),
              colors: [Color(0xFF010928), Color(0xFF00C4DC)],
            ),
            borderRadius: BorderRadius.circular(60),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(60),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SvgPicture.asset('assets/web/home/ai.svg', width: 15, height: 18),
                  const SizedBox(width: 8),
                  Text(label,
                      style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Placeholder rows shaped like the result tiles: the 44px leading square,
/// two lines.
class _SearchSkeleton extends StatelessWidget {
  const _SearchSkeleton();

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 6,
        itemBuilder: (_, _) => const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              SkeletonBox(width: 44, height: 44, radius: 12),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLine(width: 170, fontSize: 15),
                    SizedBox(height: 8),
                    SkeletonLine(width: 220, fontSize: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
