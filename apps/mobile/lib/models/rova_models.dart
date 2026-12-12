class Campus {
  const Campus({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.centerLng,
    this.centerLat,
  });

  final String id;
  final String name;
  final String slug;
  final String? description;
  final double? centerLng;
  final double? centerLat;

  factory Campus.fromJson(Map<String, dynamic> json) {
    final point = json['center'];
    double? lng;
    double? lat;
    if (point is Map) {
      final coords = point['coordinates'];
      if (coords is List && coords.length >= 2) {
        lng = (coords[0] as num?)?.toDouble();
        lat = (coords[1] as num?)?.toDouble();
      }
    }
    return Campus(
      id: json['id'] as String,
      name: (json['name'] ?? '') as String,
      slug: (json['slug'] ?? '') as String,
      description: json['description'] as String?,
      centerLng: lng,
      centerLat: lat,
    );
  }
}

class LocationCategory {
  const LocationCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.markerColor = '#2563EB',
    this.iconKey,
  });

  final String id;
  final String name;
  final String slug;
  final String markerColor;
  final String? iconKey;

  ColorValue get color => colorFromHex(markerColor);

  factory LocationCategory.fromJson(Map<String, dynamic> json) {
    return LocationCategory(
      id: json['id'] as String,
      name: (json['name'] ?? '') as String,
      slug: (json['slug'] ?? '') as String,
      markerColor: (json['marker_color'] ?? '#2563EB') as String,
      iconKey: json['icon_key'] as String?,
    );
  }
}

class RovaPlace {
  const RovaPlace({
    required this.id,
    required this.campusId,
    required this.name,
    required this.slug,
    this.description,
    this.categoryId,
    this.categoryName,
    this.categorySlug,
    this.markerColor = '#2563EB',
    this.buildingCode,
    this.addressDescription,
    this.lng,
    this.lat,
    this.accessibilityInfo,
    this.openingHours,
    this.contactInfo,
    this.imageUrl,
    this.verified = false,
  });

  final String id;
  final String campusId;
  final String name;
  final String slug;
  final String? description;
  final String? categoryId;
  final String? categoryName;
  final String? categorySlug;
  final String markerColor;
  final String? buildingCode;
  final String? addressDescription;
  final double? lng;
  final double? lat;
  final Map<String, dynamic>? accessibilityInfo;
  final Map<String, dynamic>? openingHours;
  final Map<String, dynamic>? contactInfo;
  final String? imageUrl;
  final bool verified;

  ColorValue get color => colorFromHex(markerColor);

  factory RovaPlace.fromJson(Map<String, dynamic> json) {
    final category = json['location_categories'];
    final point = json['point'];
    double? lng;
    double? lat;
    if (point is Map) {
      final coords = point['coordinates'];
      if (coords is List && coords.length >= 2) {
        lng = (coords[0] as num?)?.toDouble();
        lat = (coords[1] as num?)?.toDouble();
      }
    }
    final categoryMap = category is Map<String, dynamic> ? category : null;
    return RovaPlace(
      id: json['id'] as String,
      campusId: (json['campus_id'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      slug: (json['slug'] ?? '') as String,
      description: json['description'] as String?,
      categoryId: json['category_id'] as String?,
      categoryName: categoryMap?['name'] as String?,
      categorySlug: categoryMap?['slug'] as String?,
      markerColor: (categoryMap?['marker_color'] ?? '#2563EB') as String,
      buildingCode: json['building_code'] as String?,
      addressDescription: json['address_description'] as String?,
      lng: lng,
      lat: lat,
      accessibilityInfo: json['accessibility_info'] is Map<String, dynamic>
          ? json['accessibility_info'] as Map<String, dynamic>
          : null,
      openingHours: json['opening_hours'] is Map<String, dynamic>
          ? json['opening_hours'] as Map<String, dynamic>
          : null,
      contactInfo: json['contact_info'] is Map<String, dynamic>
          ? json['contact_info'] as Map<String, dynamic>
          : null,
      imageUrl: json['image_url'] as String?,
      verified: (json['verification_status'] ?? '') == 'verified',
    );
  }
}

class LocationReview {
  const LocationReview({
    required this.id,
    required this.locationId,
    required this.authorId,
    required this.rating,
    this.title,
    this.body,
    this.recommended = false,
    this.createdAt,
  });

  final String id;
  final String locationId;
  final String authorId;
  final int rating;
  final String? title;
  final String? body;
  final bool recommended;
  final DateTime? createdAt;

  factory LocationReview.fromJson(Map<String, dynamic> json) {
    return LocationReview(
      id: json['id'] as String,
      locationId: (json['location_id'] ?? '') as String,
      authorId: (json['author_id'] ?? '') as String,
      rating: (json['rating'] ?? 0) as int,
      title: json['title'] as String?,
      body: json['body'] as String?,
      recommended: (json['recommended'] ?? false) as bool,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
    );
  }
}

class SponsoredPlacement {
  const SponsoredPlacement({
    required this.id,
    required this.campusId,
    required this.locationId,
    required this.label,
    this.imageUrl,
    this.destinationUrl,
    this.priority = 0,
  });

  final String id;
  final String campusId;
  final String locationId;
  final String label;
  final String? imageUrl;
  final String? destinationUrl;
  final int priority;

  factory SponsoredPlacement.fromJson(Map<String, dynamic> json) {
    return SponsoredPlacement(
      id: json['id'] as String,
      campusId: (json['campus_id'] ?? '') as String,
      locationId: (json['location_id'] ?? '') as String,
      label: (json['label'] ?? 'Sponsored') as String,
      imageUrl: json['image_url'] as String?,
      destinationUrl: json['destination_url'] as String?,
      priority: (json['priority'] ?? 0) as int,
    );
  }
}

class RouteResult {
  const RouteResult({
    required this.coordinates,
    required this.distanceMeters,
    required this.durationSeconds,
    this.steps = const [],
    this.source = 'Mapbox Directions',
  });

  final List<List<double>> coordinates;
  final double distanceMeters;
  final double durationSeconds;
  final List<String> steps;
  final String source;
}

class AppUser {
  const AppUser({
    required this.id,
    this.fullName,
    this.avatarUrl,
    this.role = 'user',
    this.status = 'active',
  });

  final String id;
  final String? fullName;
  final String? avatarUrl;
  final String role;
  final String status;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      role: (json['role'] ?? 'user') as String,
      status: (json['status'] ?? 'active') as String,
    );
  }
}

typedef ColorValue = int;

int colorFromHex(String hex) {
  final cleaned = hex.replaceAll('#', '');
  return int.parse('FF$cleaned', radix: 16);
}
