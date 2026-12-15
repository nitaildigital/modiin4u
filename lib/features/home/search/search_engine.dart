import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../../core/providers/content_language.dart';
import '../../../shared/search_match.dart';
import '../../businesses/models/business.dart';
import '../../deals/models/offer.dart';
import '../../events/models/event.dart';
import '../../news/models/article.dart';
import '../../realestate/models/listing.dart';

enum HitKind { business, event, deal, listing, news }

/// One row in the search results, whatever it came from.
class SearchHit {
  final HitKind kind;
  final String title;
  final String subtitle;
  final IconData icon;
  final String route;

  /// The Hebrew word for its kind, which the desktop results page files it
  /// under.
  final String category;

  /// The record's photo, when it carries one; the tile falls back to `icon`.
  final String? imageUrl;

  const SearchHit({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    required this.category,
    this.imageUrl,
  });
}

/// A category that answers the words, and how many businesses its page lists.
class CategoryHit {
  final String id;
  final String name;
  final int count;

  const CategoryHit({required this.id, required this.name, required this.count});

  /// Its list, as the Businesses tab opens it.
  String get route => '/businesses/category/$id?title=${Uri.encodeComponent(name)}';
}

class SearchGroup {
  final HitKind kind;
  final List<SearchHit> hits;

  const SearchGroup(this.kind, this.hits);
}

/// Everything that answers a query: the categories, then the hits by kind in
/// the order businesses, events, deals, listings, news.
class SearchResults {
  final List<CategoryHit> categories;
  final List<SearchGroup> groups;

  const SearchResults({this.categories = const [], this.groups = const []});

  List<SearchHit> get hits => [for (final g in groups) ...g.hits];
  int get total => groups.fold(0, (n, g) => n + g.hits.length);
  bool get isEmpty => categories.isEmpty && groups.isEmpty;

  /// How many of each kind show while someone types.
  static const _few = {
    HitKind.business: 4,
    HitKind.event: 3,
    HitKind.deal: 2,
    HitKind.listing: 2,
    HitKind.news: 3,
  };

  /// A few of each kind; with only one kind to show there is room for a few
  /// more of it.
  List<SearchGroup> get few => [
    for (final g in groups)
      SearchGroup(g.kind, g.hits.take(groups.length == 1 ? 6 : _few[g.kind]!).toList()),
  ];
}

/// The rows the search looks through.
class SearchSources {
  /// Businesses and parks.
  final List<Business> businesses;

  /// The switched-on business categories, in the panel's order, and which
  /// business is filed under which (`entity_categories`).
  final List<Map<String, dynamic>> categoryRows;
  final List<Map<String, dynamic>> categoryLinks;
  final List<Event> events;
  final List<Offer> offers;
  final List<Listing> listings;

  /// Newest first.
  final List<Article> articles;

  const SearchSources({
    this.businesses = const [],
    this.categoryRows = const [],
    this.categoryLinks = const [],
    this.events = const [],
    this.offers = const [],
    this.listings = const [],
    this.articles = const [],
  });
}

typedef _Row<T> = ({T row, SearchFields fields});

class _Category {
  final String id;
  final String nameHe;
  final String? nameEn;
  final bool main;
  final int count;
  final List<String> keys;

  const _Category(this.id, this.nameHe, this.nameEn, this.main, this.count, this.keys);

  /// Named when asked, so it follows the language showing.
  CategoryHit get hit => CategoryHit(id: id, name: localName(nameHe, nameEn), count: count);
}

/// The sources with what each row is matched on worked out once, rather than
/// at every letter typed. The matching and the order are the website's
/// (site/src/lib/data/search.ts).
class SearchIndex {
  SearchIndex(SearchSources s) {
    // The old site's lists kept out of the menus ("open during the war",
    // "businesses on the site") are no description of what a business does.
    final shown = {
      for (final r in s.categoryRows)
        if (r['in_menus'] != false) r['id'] as String: r,
    };
    List<String> keysOf(Map<String, dynamic> c) => [
      categoryKey(c['name'] as String?),
      categoryKey(c['name_en'] as String?),
    ].where((k) => k.isNotEmpty).toList();

    // What each business is filed under, a sub-category bringing its
    // parent's name with it: a pizzeria is also found under restaurants.
    final listed = {for (final b in s.businesses) if (!b.isPark) b.id};
    final filed = <String, Set<String>>{};
    final members = <String, Set<String>>{};
    for (final link in s.categoryLinks) {
      final category = shown[link['category_id']];
      if (category == null) continue;
      final business = link['entity_id'] as String;
      final parent = shown[category['parent_id']];
      for (final at in [category, ?parent]) {
        filed.putIfAbsent(business, () => {}).addAll(keysOf(at));
        // Counted as the category's page lists them.
        if (listed.contains(business)) {
          members.putIfAbsent(at['id'] as String, () => {}).add(business);
        }
      }
    }

    _categories = [
      for (final c in shown.values)
        if ((members[c['id']]?.length ?? 0) > 0)
          _Category(
            c['id'] as String,
            (c['name'] as String?) ?? '',
            c['name_en'] as String?,
            c['parent_id'] == null,
            members[c['id']]!.length,
            keysOf(c),
          ),
    ];
    _businesses = [
      for (final b in s.businesses)
        (
          row: b,
          fields: SearchFields.of(
            [b.nameHe, b.nameEn],
            text: [b.description],
            cats: filed[b.id]?.toList() ?? const [],
          ),
        ),
    ];
    _events = [
      for (final e in s.events) (row: e, fields: SearchFields.of([e.title], text: [e.shortDescription])),
    ];
    _offers = [
      for (final o in s.offers)
        (row: o, fields: SearchFields.of([o.name, o.businessNameHe, o.businessNameEn], text: [o.description])),
    ];
    _listings = [
      for (final l in s.listings) (row: l, fields: SearchFields.of([l.title], text: [l.address])),
    ];
    _articles = [
      for (final a in s.articles) (row: a, fields: SearchFields.of([a.title], text: [a.slug])),
    ];
  }

  late final List<_Category> _categories;
  late final List<_Row<Business>> _businesses;
  late final List<_Row<Event>> _events;
  late final List<_Row<Offer>> _offers;
  late final List<_Row<Listing>> _listings;
  late final List<_Row<Article>> _articles;

  /// Two categories under one name (the panel has two spelt "Asian" in
  /// English) are offered once, the fuller one.
  static List<CategoryHit> _unique(Iterable<_Category> from, int most) {
    final seen = <String>{};
    return [
      for (final c in from)
        if (seen.add(c.hit.name.trim())) c.hit,
    ].take(most).toList();
  }

  /// The main categories with the most businesses, offered before anything is
  /// typed and when nothing matches.
  List<CategoryHit> browse() =>
      _unique(_categories.where((c) => c.main).toList()..sort((a, b) => b.count - a.count), 8);

  /// The rows answering every word, ordered by [first] (lower goes up), then
  /// by how well each answers where [byScore], then as they were held.
  static List<T> _answering<T>(
    List<_Row<T>> rows,
    List<String> words, {
    bool Function(T)? keep,
    int Function(T)? first,
    int Function(T, T)? last,
    bool byScore = true,
  }) {
    final found = <({T row, double score, int at})>[];
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i].row;
      if (keep != null && !keep(row)) continue;
      final s = score(rows[i].fields, words);
      if (s != null) found.add((row: row, score: s, at: i));
    }
    found.sort((a, b) {
      var order = first == null ? 0 : first(a.row) - first(b.row);
      if (order == 0 && byScore) order = a.score.compareTo(b.score);
      if (order == 0 && last != null) order = last(a.row, b.row);
      // Dart's sort does not keep equal rows as they were.
      return order != 0 ? order : a.at - b.at;
    });
    return [for (final f in found) f.row];
  }

  static String _join(List<String?> parts) => parts
      .map((p) => (p ?? '').replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim())
      .where((p) => p.isNotEmpty)
      .join(' · ');

  /// Everything that answers [query]. Businesses (parks too) stand with a
  /// running promotion first, then the better match — a name before a
  /// category, a category before a description — then those with a picture;
  /// events are those still to come; deals those still running; articles the
  /// better match first, and the newest first among equals. Businesses,
  /// listings and articles stop at a hundred each.
  SearchResults find(String query, {DateTime? now}) {
    final words = queryWords(query);
    if (words.isEmpty) return const SearchResults();
    final at = now ?? DateTime.now();
    final today = DateTime(at.year, at.month, at.day);
    int picture(Business b) => (b.imageUrl ?? '').trim().isEmpty ? 1 : 0;

    final businesses = [
      for (final b in _answering(
        _businesses,
        words,
        // An approved request only, as the website's search: the panel's
        // "Promoted" switch is for the category pages (15 Dec).
        first: (b) => b.promotedUntil?.isAfter(DateTime.now()) ?? false ? 0 : 1,
        last: (a, b) => picture(a) - picture(b),
      ).take(100))
        SearchHit(
          kind: HitKind.business,
          title: b.name,
          subtitle: _join([b.description, b.neighborhood]),
          icon: IconsaxPlusLinear.shop,
          route: '/business/${b.id}',
          category: 'עסק',
          imageUrl: b.imageUrl,
        ),
    ];

    // An event is still to come until the day it ends (or starts, when it
    // gives no end) is over, so one running today is found.
    final events = [
      for (final e in _answering(
        _events,
        words,
        keep: (e) {
          final last = e.endDate ?? e.startDate;
          return last == null || !DateTime(last.year, last.month, last.day).isBefore(today);
        },
      ))
        SearchHit(
          kind: HitKind.event,
          title: e.title,
          subtitle: _join([e.venueName, e.displayTime]),
          icon: IconsaxPlusLinear.calendar_1,
          route: '/event/${e.id}',
          category: 'אירוע',
          imageUrl: e.imageUrl,
        ),
    ];

    final deals = [
      for (final o in _answering(
        _offers,
        words,
        keep: (o) => !o.hasExpired,
        first: (o) => o.isPromoted ? 0 : 1,
      ))
        SearchHit(
          kind: HitKind.deal,
          title: o.name,
          subtitle: o.businessName ?? '',
          icon: IconsaxPlusLinear.ticket_discount,
          route: '/deal/${o.id}',
          category: 'הטבה',
          imageUrl: o.imageUrl,
        ),
    ];

    final listings = [
      for (final l in _answering(_listings, words, byScore: false).take(100))
        SearchHit(
          kind: HitKind.listing,
          title: l.title,
          subtitle: _join([l.address, l.neighborhoodName]),
          icon: IconsaxPlusLinear.building_3,
          route: '/listing/${l.id}',
          category: 'נדל״ן',
          imageUrl: l.coverUrl,
        ),
    ];

    final articles = [
      for (final a in _answering(_articles, words).take(100))
        SearchHit(
          kind: HitKind.news,
          title: a.title,
          subtitle: _join([a.excerpt ?? a.subtitle]),
          icon: IconsaxPlusLinear.document_text,
          route: '/article/${a.id}',
          category: 'חדשות',
          imageUrl: a.imageUrl,
        ),
    ];

    final categories = [
      for (final c in _categories)
        if (categoryScore(c.keys, words) case final s?) (category: c, score: s),
    ]..sort((a, b) => a.score != b.score ? a.score - b.score : b.category.count - a.category.count);

    return SearchResults(
      categories: _unique(categories.map((c) => c.category), 3),
      groups: [
        for (final g in [
          SearchGroup(HitKind.business, businesses),
          SearchGroup(HitKind.event, events),
          SearchGroup(HitKind.deal, deals),
          SearchGroup(HitKind.listing, listings),
          SearchGroup(HitKind.news, articles),
        ])
          if (g.hits.isNotEmpty) g,
      ],
    );
  }
}
