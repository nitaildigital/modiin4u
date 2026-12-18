import '../../../core/providers/content_language.dart';

/// A resident's recommendation (00098), with the place it tags.
///
/// Exactly one of a business (or park), an event, or a new place's name is
/// set: the database refuses anything else.
class Post {
  final String id;
  final String authorId;
  final String authorName;
  final String? authorAvatarUrl;
  final String? businessId;
  final String? businessName;
  final String? eventId;
  final String? eventTitle;
  final String? newPlaceName;
  final String? neighborhoodId;
  final String? neighborhoodHe;
  final String? neighborhoodEn;
  final String? title;
  final String body;
  final List<String> photos;
  final String status;
  final int meTooCount;
  final DateTime? approvedAt;

  const Post({
    required this.id,
    required this.authorId,
    this.authorName = '',
    this.authorAvatarUrl,
    this.businessId,
    this.businessName,
    this.eventId,
    this.eventTitle,
    this.newPlaceName,
    this.neighborhoodId,
    this.neighborhoodHe,
    this.neighborhoodEn,
    this.title,
    required this.body,
    this.photos = const [],
    this.status = 'approved',
    this.meTooCount = 0,
    this.approvedAt,
  });

  bool get isPending => status == 'pending';

  /// Null when the tagged business or event has since been removed or is no
  /// longer public; the card then shows no place rather than a guess.
  String? get placeName => businessName ?? eventTitle ?? newPlaceName;

  /// Where the place's name leads. A new place has no page until approved.
  String? get placeRoute => businessId != null && businessName != null
      ? '/business/$businessId'
      : eventId != null && eventTitle != null
      ? '/event/$eventId'
      : null;

  String? get neighborhood =>
      neighborhoodHe == null ? null : localName(neighborhoodHe!, neighborhoodEn);

  factory Post.fromJson(Map<String, dynamic> json) {
    final business = json['businesses'];
    final event = json['events'];
    final hood = json['neighborhoods'];
    String? text(Object? v) => v is String && v.trim().isNotEmpty ? v.trim() : null;
    return Post(
      id: json['id'] as String,
      authorId: json['author_id'] as String? ?? '',
      authorName: text(json['author_name']) ?? '',
      authorAvatarUrl: text(json['author_avatar_url']),
      businessId: json['business_id'] as String?,
      businessName: business is Map ? text(business['name']) : null,
      eventId: json['event_id'] as String?,
      eventTitle: event is Map ? text(event['title']) : null,
      newPlaceName: text(json['new_place_name']),
      neighborhoodId: json['neighborhood_id'] as String?,
      neighborhoodHe: hood is Map ? text(hood['name']) : null,
      neighborhoodEn: hood is Map ? text(hood['name_en']) : null,
      title: text(json['title']),
      body: json['body'] as String? ?? '',
      photos: [for (final p in (json['photos'] as List? ?? const [])) p as String],
      status: json['status'] as String? ?? 'pending',
      meTooCount: (json['me_too_count'] as num?)?.toInt() ?? 0,
      approvedAt: DateTime.tryParse(json['approved_at'] as String? ?? ''),
    );
  }
}

/// What a recommendation can tag, as the create form's search finds it.
class PlaceHit {
  /// 'business', 'park' or 'event'.
  final String kind;
  final String id;
  final String name;
  final String? neighborhoodId;

  /// Under the name, so the wrong branch is not tagged.
  final String? neighborhood;

  const PlaceHit({
    required this.kind,
    required this.id,
    required this.name,
    this.neighborhoodId,
    this.neighborhood,
  });
}
