import 'package:flutter_test/flutter_test.dart';
import 'package:modiin4u/features/businesses/models/business.dart';
import 'package:modiin4u/features/businesses/providers/business_providers.dart';

/// The order of a category page (00096): the panel's places, then the rest
/// as they came; and when a business counts as promoted.
void main() {
  String day(int days) => DateTime.now().add(Duration(days: days)).toUtc().toIso8601String();

  test('places come first, in their order, and ties keep the arrival order', () {
    final rows = ['a', 'b', 'c', 'd', 'e'];
    expect(placedFirst(rows, {'e': 1, 'c': 2, 'b': 2}, (r) => r), ['e', 'b', 'c', 'a', 'd']);
    expect(placedFirst(rows, const {}, (r) => r), rows);
  });

  test('promoted only inside its dates', () {
    expect(promotedNow({'is_featured': true}), isTrue);
    expect(promotedNow({'is_featured': true, 'featured_start': day(-1), 'featured_end': day(1)}), isTrue);
    expect(promotedNow({'is_featured': true, 'featured_start': day(1)}), isFalse);
    expect(promotedNow({'is_featured': true, 'featured_end': day(-1)}), isFalse);
    expect(promotedNow({'is_featured': false, 'featured_end': day(1)}), isFalse);
    expect(promotedNow({'is_featured': false, 'promoted_until': day(1)}), isTrue);
    expect(promotedNow({'is_featured': false, 'promoted_until': day(-1)}), isFalse);
  });
}
