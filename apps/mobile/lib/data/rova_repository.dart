import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../models/rova_models.dart';

class RovaRepository {
  SupabaseClient? get client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<List<Campus>> fetchCampuses() async {
    final c = client;
    if (c == null) return const [];
    final data = await c
        .from('campuses')
        .select('id,name,slug,description,center')
        .eq('status', 'active')
        .order('name');
    return (data as List).map((e) => Campus.fromJson(e)).toList();
  }

  Future<List<LocationCategory>> fetchCategories({String? campusId}) async {
    final c = client;
    if (c == null) return const [];
    var q = c
        .from('location_categories')
        .select('id,name,slug,marker_color,icon_key')
        .eq('status', 'active');
    if (campusId != null) q = q.eq('campus_id', campusId);
    final data = await q.order('name');
    return (data as List).map((e) => LocationCategory.fromJson(e)).toList();
  }

  Future<List<RovaPlace>> fetchPlaces({
    String? campusId,
    String? query,
    String? categorySlug,
    int limit = 200,
  }) async {
    final c = client;
    if (c == null) return const [];
    var q = c
        .from('locations')
        .select(
          'id,campus_id,category_id,name,slug,description,building_code,address_description,point,accessibility_info,opening_hours,contact_info,verification_status,location_categories(name,slug,marker_color)',
        )
        .eq('status', 'active')
        .eq('verification_status', 'verified');
    if (campusId != null) q = q.eq('campus_id', campusId);
    if (query != null && query.trim().isNotEmpty) {
      final safe = query.replaceAll(RegExp(r'[\\%_(),.]'), ' ').trim();
      if (safe.isNotEmpty) q = q.ilike('name', '%$safe%');
    }
    if (categorySlug != null && categorySlug.isNotEmpty) {
      q = q.eq('location_categories.slug', categorySlug);
    }
    final data = await q.order('name').limit(limit);
    return (data as List).map((e) => RovaPlace.fromJson(e)).toList();
  }

  Future<List<LocationReview>> fetchReviews(String locationId) async {
    final c = client;
    if (c == null) return const [];
    try {
      final data = await c
          .from('location_reviews')
          .select('id,location_id,author_id,rating,title,body,recommended,created_at')
          .eq('location_id', locationId)
          .eq('status', 'published')
          .order('created_at', ascending: false);
      return (data as List).map((e) => LocationReview.fromJson(e)).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, ({int count, double average})>> fetchReviewSummaries(
    String campusId,
  ) async {
    final c = client;
    if (c == null) return const {};
    try {
      final data = await c
          .from('location_reviews')
          .select('location_id,rating')
          .eq('status', 'published');
      final result = <String, ({int count, double average})>{};
      final groups = <String, List<int>>{};
      for (final row in data as List) {
        final locationId = row['location_id'] as String?;
        final rating = (row['rating'] as num?)?.toInt();
        if (locationId == null || rating == null) continue;
        groups.putIfAbsent(locationId, () => []).add(rating);
      }
      for (final entry in groups.entries) {
        final values = entry.value;
        result[entry.key] = (
          count: values.length,
          average: values.reduce((a, b) => a + b) / values.length,
        );
      }
      return result;
    } catch (_) {
      return const {};
    }
  }

  Future<List<SponsoredPlacement>> fetchSponsorships(String campusId) async {
    final c = client;
    if (c == null) return const [];
    try {
      final data = await c
          .from('location_sponsorships')
          .select('id,campus_id,location_id,label,image_url,destination_url,priority')
          .eq('campus_id', campusId)
          .eq('status', 'active')
          .order('priority', ascending: false);
      return (data as List).map((e) => SponsoredPlacement.fromJson(e)).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> submitReport({
    required String campusId,
    required String type,
    required String details,
    String? locationId,
  }) async {
    final c = client;
    if (c == null) throw StateError('Supabase is not configured');
    final user = c.auth.currentUser;
    if (user == null) throw StateError('Sign in to submit feedback');
    await c.from('location_reports').insert({
      'campus_id': campusId,
      'location_id': locationId,
      'submitted_by': user.id,
      'report_type': type,
      'details': details,
    });
  }

  Future<void> submitReview({
    required String locationId,
    required int rating,
    String? title,
    String? body,
    bool recommended = false,
  }) async {
    final c = client;
    if (c == null) throw StateError('Supabase is not configured');
    final user = c.auth.currentUser;
    if (user == null) throw StateError('Sign in to review places');
    await c.from('location_reviews').insert({
      'location_id': locationId,
      'author_id': user.id,
      'rating': rating,
      'title': title,
      'body': body,
      'recommended': recommended,
      'status': 'published',
    });
  }

  Future<Set<String>> fetchFavoriteIds(String userId) async {
    final c = client;
    if (c == null) return const {};
    final data = await c
        .from('favorites')
        .select('location_id')
        .eq('user_id', userId);
    return (data as List)
        .map((e) => e['location_id'] as String)
        .toSet();
  }

  Future<void> toggleFavorite(String userId, String locationId, bool isFavorite) async {
    final c = client;
    if (c == null) return;
    if (isFavorite) {
      await c.from('favorites').delete().eq('user_id', userId).eq('location_id', locationId);
    } else {
      await c.from('favorites').insert({'user_id': userId, 'location_id': locationId});
    }
  }

  Future<AppUser?> fetchProfile(String userId) async {
    final c = client;
    if (c == null) return null;
    final data = await c
        .from('profiles')
        .select('id,full_name,avatar_url,role,status')
        .eq('id', userId)
        .maybeSingle();
    if (data == null) return null;
    return AppUser.fromJson(data);
  }

  Future<void> updateProfile(String userId, {String? fullName}) async {
    final c = client;
    if (c == null) return;
    await c.from('profiles').update({'full_name': fullName}).eq('id', userId);
  }

  Future<List<RovaPlace>> searchGooglePlaces(
    String query, {
    double? lng,
    double? lat,
  }) async {
    if (!AppConfig.hasGooglePlaces) return const [];
    try {
      final response = await http.post(
        Uri.parse('https://places.googleapis.com/v1/places:searchText'),
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': AppConfig.googlePlacesKey,
          'X-Goog-FieldMask':
              'places.displayName,places.formattedAddress,places.location,places.rating,places.userRatingCount,places.id',
        },
        body: jsonEncode({
          'textQuery': query,
          if (lng != null && lat != null)
            'locationBias': {
              'circle': {
                'center': {'latitude': lat, 'longitude': lng},
                'radius': 3000.0,
              },
            },
          'maxResultCount': 8,
        }),
      );
      if (response.statusCode != 200) return const [];
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final places = body['places'] as List? ?? const [];
      return places.map((raw) {
        final item = raw as Map<String, dynamic>;
        final location = item['location'] as Map<String, dynamic>?;
        return RovaPlace(
          id: 'google-${item['id']}',
          campusId: '',
          name: (item['displayName']?['text'] ?? query) as String,
          slug: '',
          description: item['formattedAddress'] as String?,
          addressDescription: item['formattedAddress'] as String?,
          markerColor: '#2563EB',
          lng: (location?['longitude'] as num?)?.toDouble(),
          lat: (location?['latitude'] as num?)?.toDouble(),
          verified: false,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<RovaPlace>> searchMapbox(String query, {double? lng, double? lat}) async {
    if (!AppConfig.hasMapbox) return const [];
    try {
      final uri = Uri.parse(
        'https://api.mapbox.com/geocoding/v5/mapbox.places/${Uri.encodeComponent(query)}.json',
      ).replace(
        queryParameters: {
          'access_token': AppConfig.mapboxToken,
          'limit': '8',
          'types': 'poi,address,place',
          if (lng != null && lat != null) 'proximity': '$lng,$lat',
        },
      );
      final response = await http.get(uri);
      if (response.statusCode != 200) return const [];
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final features = body['features'] as List? ?? const [];
      return features.map((raw) {
        final item = raw as Map<String, dynamic>;
        final center = item['center'] as List?;
        return RovaPlace(
          id: 'mapbox-${item['id']}',
          campusId: '',
          name: (item['text'] ?? query) as String,
          slug: '',
          description: item['place_name'] as String?,
          addressDescription: item['place_name'] as String?,
          markerColor: '#2563EB',
          lng: center != null && center.length >= 2 ? (center[0] as num).toDouble() : null,
          lat: center != null && center.length >= 2 ? (center[1] as num).toDouble() : null,
          verified: false,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<RouteResult?> fetchRoute({
    required double originLng,
    required double originLat,
    required double destinationLng,
    required double destinationLat,
  }) async {
    if (!AppConfig.hasMapbox) return null;
    final uri = Uri.parse(
      'https://api.mapbox.com/directions/v5/mapbox/walking/'
      '$originLng,$originLat;$destinationLng,$destinationLat',
    ).replace(
      queryParameters: {
        'access_token': AppConfig.mapboxToken,
        'geometries': 'geojson',
        'overview': 'full',
        'steps': 'true',
      },
    );
    final response = await http.get(uri);
    if (response.statusCode != 200) return null;
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final routes = body['routes'] as List?;
    if (routes == null || routes.isEmpty) return null;
    final route = routes.first as Map<String, dynamic>;
    final geometry = route['geometry'] as Map<String, dynamic>?;
    final coords = geometry?['coordinates'] as List?;
    if (coords == null) return null;
    final steps = <String>[];
    final legs = route['legs'] as List? ?? const [];
    for (final leg in legs) {
      for (final step in (leg as Map<String, dynamic>)['steps'] as List? ?? const []) {
        final maneuver = (step as Map<String, dynamic>)['maneuver'] as Map<String, dynamic>?;
        final instruction = maneuver?['instruction'] as String?;
        if (instruction != null && instruction.isNotEmpty) steps.add(instruction);
      }
    }
    return RouteResult(
      coordinates: coords
          .map((e) => ((e as List).map((n) => (n as num).toDouble()).toList()))
          .toList(),
      distanceMeters: (route['distance'] as num?)?.toDouble() ?? 0,
      durationSeconds: (route['duration'] as num?)?.toDouble() ?? 0,
      steps: steps,
      source: 'Mapbox Directions',
    );
  }
}

