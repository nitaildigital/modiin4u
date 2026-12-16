import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'admin_table_notifier.dart';
import 'site_refresh.dart';

/// Offers, on the live table.
///
/// The editor used to write `title`, `business_name`, `discount_type`,
/// `discount_value`, `original_price` and `discounted_price` — none of them
/// columns — and never the required `business_id`, so nothing could be
/// saved; the list read `title` where the column is `name`, and showed no
/// names at all. This writes the table's own columns.
final adminOfferListProvider =
    StateNotifierProvider.autoDispose<
      AdminOfferListNotifier,
      AsyncValue<List<Map<String, dynamic>>>
    >((ref) {
      return AdminOfferListNotifier();
    });

class AdminOfferListNotifier extends AdminTableNotifier {
  AdminOfferListNotifier()
    : super(
        table: 'offers',
        searchColumns: const ['name', 'code'],
        columns: '*, businesses(id, name)',
        orderBy: 'created_at',
        softDeleteStatus: 'expired',
        // Counted by the site as residents claim and redeem; a form that sent
        // them back would overwrite newer numbers with the ones it opened with.
        readOnlyColumns: const {
          'id',
          'created_at',
          'updated_at',
          'view_count',
          'claim_count',
          'redeem_count',
        },
      );

  Future<void> createOffer(Map<String, dynamic> o) async {
    await create(o);
    _refresh([o['business_id']]);
  }

  /// A deal moved to another business changes both pages.
  Future<void> updateOffer(String id, Map<String, dynamic> f) async {
    final was = loadedRow(id)?['business_id'];
    await update(id, f);
    _refresh([was, f['business_id']]);
  }

  @override
  Future<void> updateStatus(String id, String status) async {
    final business = loadedRow(id)?['business_id'];
    await super.updateStatus(id, status);
    _refresh([business]);
  }

  /// The deal stands on its business's page and on its cards.
  void _refresh(List<Object?> businesses) {
    final ids = businesses.whereType<String>().toSet();
    if (ids.isNotEmpty) unawaited(refreshSite(businesses: ids));
  }

  /// Marks the offer expired rather than removing it (`softDeleteStatus`): it
  /// leaves the site and comes back by setting it active again.
  Future<void> deleteOffer(String id) => remove(id);
}
