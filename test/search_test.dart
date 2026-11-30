import 'package:flutter_test/flutter_test.dart';
import 'package:modiin4u/features/businesses/models/business.dart';
import 'package:modiin4u/features/deals/models/offer.dart';
import 'package:modiin4u/features/events/models/event.dart';
import 'package:modiin4u/features/home/search/search_engine.dart';
import 'package:modiin4u/shared/search_match.dart';

/// The app's search finds and orders what the website's does
/// (site/src/lib/search-match.ts).
void main() {
  SearchFields fields(String name, {List<String> cats = const [], String? text}) =>
      SearchFields.of([name], text: [text], cats: cats.map(categoryKey).toList());
  double? match(SearchFields row, String query) => score(row, queryWords(query));

  group('matching', () {
    final plumber = fields('דוד כהן', cats: ['אינסטלטור במודיעין', 'Plumber']);

    test('a category finds a business, singular or plural', () {
      for (final q in ['plumber', 'plumbers', 'אינסטלטור', 'אינסטלטורים']) {
        expect(match(plumber, q), 2, reason: q);
      }
      expect(match(fields('x', cats: ['מסעדות']), 'מסעדה'), 2);
      expect(match(fields('x', cats: ['Dentists in Modiin']), 'dentist'), 2);
      expect(match(fields('יוסי', cats: ['מוסכים במודיעין']), 'מוסך'), 2);
    });

    test('the city narrows nothing beside other words', () {
      expect(match(plumber, 'אינסטלטור במודיעין'), 2);
      expect(match(plumber, 'plumber in modiin'), 2);
      expect(match(plumber, 'מודיעין'), isNull);
      expect(queryWords('Modiin'), ['modiin']);
    });

    test('Hebrew as it is typed', () {
      expect(match(fields('נאיתאי'), 'נאי תאי'), 0);
      expect(match(fields('נאי תאי'), 'נאיתאי'), 0);
      expect(match(fields('פיצה אנג׳ל'), "אנג'ל"), 1);
    });

    test('every word, in any order, each within one field', () {
      expect(match(fields('פיצה פרגו'), 'פרגו פיצה'), 1);
      expect(match(fields('Pizza Prego'), 'prego sushi'), isNull);
      expect(match(const SearchFields(names: ['ab', 'cd']), 'bc'), isNull);
      expect(match(fields('x', text: 'fresh sushi daily'), 'sushi'), 3);
    });

    test('a match inside a word ranks below one beginning it', () {
      expect(match(fields('תושבת מודיעין'), 'שבת'), 1.5);
      expect(match(fields('אוכל בשבת'), 'שבת'), 1);
      expect(match(fields('לקראת והשבת'), 'שבת'), 1);
    });

    test('nothing to match', () {
      expect(queryWords('%%,()'), isEmpty);
      expect(longEnough('a'), isFalse);
      expect(longEnough(" ' "), isFalse);
      expect(longEnough('אב'), isTrue);
      expect(categoryScore(['barber'], queryWords('bars')), isNull);
    });

    test('what was typed is marked within a name', () {
      String marked(String name, String q) =>
          highlight(name, q).where((p) => p.hit).map((p) => p.text).join('|');
      expect(marked('פיצה אנג׳ל', "אנג'ל"), 'אנג׳ל');
      expect(marked('מוסכים', 'מוסך'), 'מוסכ');
      expect(highlight('מוסכים', 'מוסך').map((p) => p.text).join(), 'מוסכים');
    });
  });

  group('results', () {
    Business business(String id, String name, {String? image, DateTime? promotedUntil, bool park = false}) => Business(
      id: id,
      name: name,
      category: '',
      address: '',
      neighborhood: '',
      latitude: 0,
      longitude: 0,
      imageUrl: image,
      promotedUntil: promotedUntil,
      isPark: park,
    );
    final now = DateTime(2026, 11, 30, 12);
    final categories = <Map<String, dynamic>>[
      {'id': 'food', 'name': 'מסעדות', 'parent_id': null, 'in_menus': true},
      {'id': 'pizza', 'name': 'פיצה במודיעין', 'parent_id': 'food', 'in_menus': true},
      {'id': 'war', 'name': 'פתוחים בשבת', 'parent_id': null, 'in_menus': false},
    ];
    final index = SearchIndex(SearchSources(
      businesses: [
        business('plain', 'אצל דני'),
        business('photo', 'אצל משה', image: 'a.jpg'),
        business('named', 'פיצה פרגו'),
        business('paid', 'אצל רון', promotedUntil: DateTime(2100)),
        business('park', 'פארק פיצה', park: true),
        business('hidden', 'אצל נועה'),
      ],
      categoryRows: categories,
      categoryLinks: [
        for (final id in ['plain', 'photo', 'named', 'paid'])
          {'entity_id': id, 'category_id': 'pizza'},
        {'entity_id': 'park', 'category_id': 'pizza'},
        {'entity_id': 'hidden', 'category_id': 'war'},
      ],
      events: [
        Event(id: 'past', title: 'פיצה אתמול', startDate: DateTime(2026, 11, 29)),
        Event(id: 'running', title: 'פסטיבל פיצה', startDate: DateTime(2026, 11, 28), endDate: DateTime(2026, 11, 30)),
      ],
      offers: [
        Offer(id: 'over', name: 'פיצה בחצי', endAt: DateTime(2020)),
        Offer(id: 'live', name: 'פיצה ושתייה', endAt: DateTime(2100)),
      ],
    ));

    test('a promotion first, then names, then categories with a photo first', () {
      final businesses = index.find('פיצה', now: now).groups.first;
      expect(businesses.kind, HitKind.business);
      expect(
        businesses.hits.map((h) => h.route),
        // A name beginning with the word before one that only holds it.
        ['/business/paid', '/business/named', '/business/park', '/business/photo', '/business/plain'],
      );
    });

    test('past events and ended deals are left out, running ones found', () {
      final hits = index.find('פיצה', now: now).hits.map((h) => h.route);
      expect(hits, containsAll(['/event/running', '/deal/live']));
      expect(hits, isNot(contains('/event/past')));
      expect(hits, isNot(contains('/deal/over')));
    });

    test('categories are counted as their pages list them, parks left out', () {
      final found = index.find('פיצה', now: now).categories.single;
      expect((found.id, found.count), ('pizza', 4));
      // A sub-category's businesses count for the one above it.
      expect(index.browse().map((c) => (c.id, c.count)), [('food', 4)]);
      expect(index.find('מסעדה', now: now).categories.single.id, 'food');
    });

    test('the lists kept out of the menus are neither offered nor matched', () {
      final results = index.find('שבת', now: now);
      expect(results.isEmpty, isTrue);
    });

    test('a few of each while typing', () {
      final results = index.find('פיצה', now: now);
      expect(results.few.first.hits.length, 4);
      expect(results.total, greaterThan(results.few.fold<int>(0, (n, g) => n + g.hits.length)));
    });
  });
}
