import '../../../core/providers/content_language.dart';

/// Whether a `businesses` row is promoted now (the client, 15 Dec): the
/// panel's "Promoted" switch inside its dates — an empty date is no limit —
/// or an approved promotion request (00069) still running. The website asks
/// the same (site/src/lib/promotion.ts).
bool promotedNow(Map<String, dynamic> row) {
  final now = DateTime.now();
  DateTime? at(String column) => DateTime.tryParse(row[column] as String? ?? '');
  if (at('promoted_until')?.isAfter(now) ?? false) return true;
  return row['is_featured'] == true &&
      !(at('featured_start')?.isAfter(now) ?? false) &&
      !(at('featured_end')?.isBefore(now) ?? false);
}

class BusinessHours {
  final int dayOfWeek; // 1=Monday, 7=Sunday
  final String? openTime; // "09:00"
  final String? closeTime; // "22:00"

  const BusinessHours({required this.dayOfWeek, this.openTime, this.closeTime});

  bool get isClosed => openTime == null || closeTime == null;

  /// The closing time as printed: midnight ends the day, so "24:00".
  String? get closeLabel => closeTime == '00:00' ? '24:00' : closeTime;

  static String? _hhmm(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final parts = raw.split(':');
    return parts.length >= 2 ? '${parts[0]}:${parts[1]}' : raw;
  }

  factory BusinessHours.fromJson(Map<String, dynamic> json) {
    return BusinessHours(
      // The table stores 0 = Sunday .. 6 = Saturday, while `isOpenNow`
      // compares against Dart's `weekday`, which is 1 = Monday .. 7 = Sunday.
      dayOfWeek: switch ((json['day_of_week'] as num?)?.toInt()) {
        null => 1,
        0 => DateTime.sunday,
        final d => d,
      },
      // Postgres returns `09:00:00`; the page shows `09:00`, and `isOpenNow`
      // parses either.
      openTime: _hhmm(json['open_time'] as String?),
      closeTime: _hhmm(json['close_time'] as String?),
    );
  }
}

enum BusinessStatus { pending, active, suspended, rejected }

class Business {
  final String id;

  /// The name as written in Hebrew, and in English where the panel has one
  /// (00062); [name] is the one for the reader's language.
  final String nameHe;
  final String? nameEn;
  String get name => localName(nameHe, nameEn);
  final String slug;
  final String category;
  final String? subcategory;
  final String? description;

  /// The business's own "About" text — `full_description`, often several
  /// paragraphs. [description] is the one-line `short_description` a card
  /// shows. There used to be only [description], filled from the short one
  /// first, so the long one was never read and every About section on the
  /// site said something like "עיצוב פנים" and stopped.
  final String? about;
  final String? metaDescription;
  final String? phone;
  final String? website;
  final String? instagram;
  final String? whatsapp;
  final String? email;
  final String address;

  /// Hebrew, and English where the panel has one (00066); [neighborhood] is
  /// the reader's.
  final String neighborhoodHe;
  final String? neighborhoodEn;
  String get neighborhood => localName(neighborhoodHe, neighborhoodEn);

  /// The joined row's id, so a screen can link to the neighbourhood page.
  /// Null where the business is not filed under one.
  final String? neighborhoodId;
  final double latitude;
  final double longitude;
  final String? imageUrl;
  final String? logoUrl;
  final List<String> tags;
  final List<BusinessHours> hours;

  /// Opening hours as written — the old site kept them as free text, holiday
  /// notes and all, and the panel edits them that way (00071). Shown only
  /// when [hours] is empty, and never read for "open now": turned into
  /// day-by-day rows they would be guesses.
  final String? hoursText;

  /// The business's place on Google Maps (00073). Only the ID is kept —
  /// Google's terms — and the page asks Google for the hours when it has
  /// none of its own.
  final String? googlePlaceId;
  final double rating;
  final int reviewCount;
  final String? kosherStatus;
  final String? priceLevel;
  final bool hasDelivery;
  final bool hasOutdoorSeating;
  final bool isAccessible;
  final bool hasParking;
  final bool petFriendly;
  final bool openOnShabbat;
  final BusinessStatus status;

  /// A park rather than a business (`kind = 'park'`): the page leaves out
  /// the phone, website and menu, as the client asked.
  final bool isPark;
  final String? ownerId;

  /// Until when an approved promotion (00069) puts it at the top of the
  /// lists; null when it has none running.
  final DateTime? promotedUntil;

  /// Promoted when the row was read ([promotedNow]): it stands before the
  /// others in its lists, and its card says "Sponsored".
  final bool isPromoted;
  final DateTime createdAt;

  Business({
    required this.id,
    required String name,
    this.nameEn,
    this.slug = '',
    required this.category,
    this.subcategory,
    this.description,
    this.about,
    this.metaDescription,
    this.phone,
    this.website,
    this.instagram,
    this.whatsapp,
    this.email,
    required this.address,
    required String neighborhood,
    this.neighborhoodEn,
    this.neighborhoodId,
    required this.latitude,
    required this.longitude,
    this.imageUrl,
    this.logoUrl,
    this.tags = const [],
    this.hours = const [],
    this.hoursText,
    this.googlePlaceId,
    this.rating = 0,
    this.reviewCount = 0,
    this.kosherStatus,
    this.priceLevel,
    this.hasDelivery = false,
    this.hasOutdoorSeating = false,
    this.isAccessible = false,
    this.hasParking = false,
    this.petFriendly = false,
    this.openOnShabbat = false,
    this.status = BusinessStatus.active,
    this.isPark = false,
    this.ownerId,
    this.promotedUntil,
    this.isPromoted = false,
    DateTime? createdAt,
  }) : nameHe = name,
       neighborhoodHe = neighborhood,
       createdAt = createdAt ?? DateTime.now();

  Business copyWith({
    String? name,
    String? slug,
    String? category,
    String? subcategory,
    String? description,
    String? about,
    String? metaDescription,
    String? phone,
    String? website,
    String? instagram,
    String? whatsapp,
    String? email,
    String? address,
    String? neighborhood,
    double? latitude,
    double? longitude,
    String? imageUrl,
    String? logoUrl,
    List<String>? tags,
    List<BusinessHours>? hours,
    double? rating,
    int? reviewCount,
    String? kosherStatus,
    String? priceLevel,
    bool? hasDelivery,
    bool? hasOutdoorSeating,
    bool? isAccessible,
    bool? hasParking,
    bool? petFriendly,
    bool? openOnShabbat,
    BusinessStatus? status,
    String? ownerId,
  }) {
    return Business(
      id: id,
      name: name ?? nameHe,
      nameEn: nameEn,
      slug: slug ?? this.slug,
      category: category ?? this.category,
      subcategory: subcategory ?? this.subcategory,
      description: description ?? this.description,
      about: about ?? this.about,
      metaDescription: metaDescription ?? this.metaDescription,
      phone: phone ?? this.phone,
      website: website ?? this.website,
      instagram: instagram ?? this.instagram,
      whatsapp: whatsapp ?? this.whatsapp,
      email: email ?? this.email,
      address: address ?? this.address,
      neighborhood: neighborhood ?? neighborhoodHe,
      neighborhoodEn: neighborhood == null ? neighborhoodEn : null,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      imageUrl: imageUrl ?? this.imageUrl,
      logoUrl: logoUrl ?? this.logoUrl,
      tags: tags ?? this.tags,
      hours: hours ?? this.hours,
      hoursText: hoursText,
      googlePlaceId: googlePlaceId,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      kosherStatus: kosherStatus ?? this.kosherStatus,
      priceLevel: priceLevel ?? this.priceLevel,
      hasDelivery: hasDelivery ?? this.hasDelivery,
      hasOutdoorSeating: hasOutdoorSeating ?? this.hasOutdoorSeating,
      isAccessible: isAccessible ?? this.isAccessible,
      hasParking: hasParking ?? this.hasParking,
      petFriendly: petFriendly ?? this.petFriendly,
      openOnShabbat: openOnShabbat ?? this.openOnShabbat,
      status: status ?? this.status,
      ownerId: ownerId ?? this.ownerId,
      promotedUntil: promotedUntil,
      isPromoted: isPromoted,
      createdAt: createdAt,
    );
  }

  String get statusLabel => switch (status) {
    BusinessStatus.pending => 'ממתין לאישור',
    BusinessStatus.active => 'פעיל',
    BusinessStatus.suspended => 'מושהה',
    BusinessStatus.rejected => 'נדחה',
  };

  bool get isOpenNow => openRangeAt(DateTime.now()) != null;

  /// The opening [now] falls in, or null when closed. A closing time at or
  /// before the opening one is the next day's, so after midnight it is
  /// yesterday's row that still holds.
  BusinessHours? openRangeAt(DateTime now) {
    int minutes(String time) {
      final parts = time.split(':');
      return int.parse(parts[0]) * 60 + int.parse(parts[1]);
    }

    final yesterday = now.weekday == DateTime.monday
        ? DateTime.sunday
        : now.weekday - 1;
    for (final h in hours) {
      if (h.isClosed) continue;
      if (h.dayOfWeek != now.weekday && h.dayOfWeek != yesterday) continue;
      final open = minutes(h.openTime!);
      var close = minutes(h.closeTime!);
      if (close <= open) close += 24 * 60;
      var at = now.hour * 60 + now.minute;
      if (h.dayOfWeek != now.weekday) at += 24 * 60;
      if (at >= open && at < close) return h;
    }
    return null;
  }

  /// Maps a row of the live `businesses` table.
  ///
  /// The table holds no `category` column — categories are linked through
  /// `entity_categories` — and the neighbourhood arrives as a joined object
  /// when the query asks for it, so both degrade gracefully when absent.
  /// The kosher certification as it should read on screen, or null when the
  /// business carries none.
  String? get kosherLabel => switch (kosherStatus) {
    'rabbanut' => 'רבנות',
    'mehadrin' => 'מהדרין',
    'badatz' => 'בד״ץ',
    'other' => 'כשר',
    _ => null,
  };

  factory Business.fromJson(Map<String, dynamic> json) {
    final joinedNeighborhood = json['neighborhoods'];
    final neighborhoodName = joinedNeighborhood is Map<String, dynamic>
        ? (joinedNeighborhood['name'] as String? ?? '')
        : (json['neighborhood'] as String? ?? '');
    final neighborhoodId = joinedNeighborhood is Map<String, dynamic>
        ? joinedNeighborhood['id'] as String?
        : json['neighborhood_id'] as String?;

    final joinedHours = json['business_hours'];

    return Business(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      nameEn: json['name_en'] as String?,
      slug: (json['slug'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      subcategory: json['subcategory'] as String?,
      description:
          (json['short_description'] ?? json['full_description']) as String?,
      about: (json['full_description'] as String?)?.trim().isNotEmpty ?? false
          ? (json['full_description'] as String).trim()
          : null,
      metaDescription: json['meta_description'] as String?,
      phone: json['phone'] as String?,
      website: json['website'] as String?,
      instagram: json['instagram'] as String?,
      whatsapp: json['whatsapp'] as String?,
      email: json['email'] as String?,
      address: (json['address'] as String?) ?? '',
      neighborhood: neighborhoodName,
      neighborhoodEn: joinedNeighborhood is Map<String, dynamic>
          ? joinedNeighborhood['name_en'] as String?
          : null,
      neighborhoodId: neighborhoodId,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      imageUrl: (json['cover_url'] ?? json['og_image_url']) as String?,
      logoUrl: json['logo_url'] as String?,
      tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? const [],
      hours: joinedHours is List
          ? joinedHours
                .whereType<Map<String, dynamic>>()
                .map(BusinessHours.fromJson)
                .toList()
          : const [],
      // Line breaks as typed, whichever kind; blank means none.
      hoursText: switch ((json['hours_text'] as String?)?.replaceAll('\r\n', '\n').trim()) {
        null || '' => null,
        final text => text,
      },
      googlePlaceId: switch ((json['google_place_id'] as String?)?.trim()) {
        null || '' => null,
        final id => id,
      },
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
      kosherStatus: switch (json['kosher_level'] as String?) {
        null || '' || 'none' => null,
        final level => level,
      },
      priceLevel: json['price_level'] as String?,
      hasDelivery: json['has_delivery'] as bool? ?? false,
      hasOutdoorSeating: json['has_outdoor'] as bool? ?? false,
      isAccessible: json['is_accessible'] as bool? ?? false,
      hasParking: json['has_parking'] as bool? ?? false,
      petFriendly: json['pet_friendly'] as bool? ?? false,
      openOnShabbat: json['open_on_shabbat'] as bool? ?? false,
      status: BusinessStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => BusinessStatus.active,
      ),
      isPark: json['kind'] == 'park',
      ownerId: json['owner_id'] as String?,
      promotedUntil: DateTime.tryParse(json['promoted_until'] as String? ?? ''),
      isPromoted: promotedNow(json),
      createdAt: json['created_at'] is String
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }
}
