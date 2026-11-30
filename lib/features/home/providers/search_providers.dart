import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/cache_for.dart';
import '../../../shared/search_match.dart';
import '../../businesses/providers/business_providers.dart';
import '../../deals/providers/offer_providers.dart';
import '../../events/models/event.dart';
import '../../events/providers/event_providers.dart';
import '../../news/providers/news_providers.dart';
import '../../realestate/providers/listing_providers.dart';
import '../search/search_engine.dart';

export '../search/search_engine.dart';

/// The events the search looks through: those to come, and those still
/// running that began earlier — [eventsProvider] leaves the latter out.
final searchEventsProvider = FutureProvider.autoDispose<List<Event>>((ref) async {
  ref.cacheFor(const Duration(minutes: 2));
  final rows = await ref
      .watch(eventRepositoryProvider)
      .fetchAll(runningFrom: DateTime.now());
  return rows.map(Event.fromJson).toList();
});

/// Every read the search is made from. Most are the lists the app's pages
/// already show, so a search after a look around reads little that is new.
final _sources = <ProviderBase<AsyncValue<Object?>>>[
  businessesProvider,
  parksProvider,
  businessCategoryRowsProvider,
  businessCategoryLinksProvider,
  searchEventsProvider,
  activeOffersProvider,
  allActiveListingsProvider,
  publishedArticlesProvider,
];

/// What there is to search, as much of it as has arrived.
class SearchData {
  final SearchIndex index;

  /// Something is still on its way.
  final bool loading;

  /// Why a part could not be read; its rows are missing from [index].
  final Object? error;

  const SearchData({required this.index, this.loading = false, this.error});
}

/// Built again as each read arrives, so the first results show without
/// waiting for the last — and typing is matched in memory, asking the
/// database nothing. Let go with the search screen: held on, it would have
/// every article read again on each return to the app.
final searchDataProvider = Provider.autoDispose<SearchData>((ref) {
  final reads = [for (final source in _sources) ref.watch(source)];
  return SearchData(
    index: SearchIndex(SearchSources(
      businesses: [
        ...ref.watch(businessesProvider).valueOrNull ?? const [],
        ...ref.watch(parksProvider).valueOrNull ?? const [],
      ],
      categoryRows: ref.watch(businessCategoryRowsProvider).valueOrNull ?? const [],
      categoryLinks: ref.watch(businessCategoryLinksProvider).valueOrNull ?? const [],
      events: ref.watch(searchEventsProvider).valueOrNull ?? const [],
      offers: ref.watch(activeOffersProvider).valueOrNull ?? const [],
      listings: ref.watch(allActiveListingsProvider).valueOrNull ?? const [],
      articles: ref.watch(publishedArticlesProvider).valueOrNull ?? const [],
    )),
    loading: reads.any((r) => !r.hasValue && !r.hasError),
    error: reads.where((r) => r.hasError && !r.hasValue).firstOrNull?.error,
  );
});

/// Reads again whatever could not be read.
void retrySearch(WidgetRef ref) {
  for (final source in _sources) {
    final read = ref.read(source);
    if (read.hasError && !read.hasValue) ref.invalidate(source);
  }
}

/// Every hit for [query], for the desktop results page: businesses, events,
/// deals, listings, then news, once everything has been read.
final searchResultsProvider =
    Provider.autoDispose.family<AsyncValue<List<SearchHit>>, String>((ref, query) {
  if (queryWords(query).isEmpty) return const AsyncData([]);
  final data = ref.watch(searchDataProvider);
  if (data.loading) return const AsyncLoading();
  final hits = data.index.find(query).hits;
  // A part that could not be read must not pass for nothing found.
  final error = data.error;
  if (error != null && hits.isEmpty) return AsyncError(error, StackTrace.current);
  return AsyncData(hits);
});
