import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../data/rova_repository.dart';
import '../models/rova_models.dart';

class RovaController extends ChangeNotifier {
  RovaController({required this.repository});

  final RovaRepository repository;
  SharedPreferences? _prefs;

  bool loading = true;
  ThemeMode themeMode = ThemeMode.light;
  String? error;
  String? campusId;
  Campus? campus;
  List<Campus> campuses = const [];
  List<LocationCategory> categories = const [];
  List<RovaPlace> allPlaces = const [];
  List<RovaPlace> searchResults = const [];
  bool searching = false;
  String? selectedPlaceId;
  RovaPlace? originPlace;
  RovaPlace? destinationPlace;
  bool useCurrentLocationOrigin = false;
  RouteResult? route;
  String? routeError;
  bool routing = false;
  Map<String, ({int count, double average})> reviewSummaries = const {};
  List<SponsoredPlacement> sponsorships = const [];
  Set<String> favoriteIds = const {};
  AppUser? user;
  double? userLng;
  double? userLat;
  bool locating = false;
  bool onboardingSeen = false;
  bool accessibilityMode = false;
  bool preferWalking = true;
  bool showUserLocation = false;

  List<RovaPlace> get places =>
      searchResults.isEmpty ? allPlaces : searchResults;

  RovaPlace? get selectedPlace {
    if (selectedPlaceId == null) return null;
    try {
      return places.firstWhere((p) => p.id == selectedPlaceId);
    } catch (_) {
      try {
        return allPlaces.firstWhere((p) => p.id == selectedPlaceId);
      } catch (_) {
        return null;
      }
    }
  }

  List<RovaPlace> hotspotsFor(String? categorySlug) {
    final base = allPlaces.where((place) {
      final text = '${place.categoryName ?? ''} ${place.categorySlug ?? ''} ${place.name}'.toLowerCase();
      final isHotspot = text.contains('eat') ||
          text.contains('food') ||
          text.contains('cafe') ||
          text.contains('restaurant') ||
          text.contains('shop') ||
          text.contains('bank') ||
          text.contains('health') ||
          text.contains('sport');
      if (categorySlug != null && categorySlug.isNotEmpty) {
        return place.categorySlug == categorySlug;
      }
      return isHotspot;
    }).toList();
    base.sort((a, b) => a.name.compareTo(b.name));
    return base;
  }

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    onboardingSeen = _prefs?.getBool('onboarding_seen') ?? false;
    accessibilityMode = _prefs?.getBool('accessibility_mode') ?? false;
    preferWalking = _prefs?.getBool('prefer_walking') ?? true;
    await _restoreSession();
    await loadCampusData();
    loading = false;
    notifyListeners();
  }

  Future<void> _restoreSession() async {
    final c = repository.client;
    if (c == null) return;
    final session = c.auth.currentSession;
    if (session != null) {
      user = await repository.fetchProfile(session.user.id);
    }
    c.auth.onAuthStateChange.listen((state) async {
      final currentUser = state.session?.user;
      if (currentUser == null) {
        user = null;
        favoriteIds = const {};
      } else {
        user = await repository.fetchProfile(currentUser.id);
        favoriteIds = await repository.fetchFavoriteIds(currentUser.id);
      }
      notifyListeners();
    });
  }

  Future<void> loadCampusData() async {
    try {
      campuses = await repository.fetchCampuses();
      campus = campuses.isEmpty ? null : campuses.first;
      campusId = campus?.id;
      categories = await repository.fetchCategories(campusId: campusId);
      allPlaces = await repository.fetchPlaces(campusId: campusId);
      reviewSummaries = campusId == null
          ? const {}
          : await repository.fetchReviewSummaries(campusId!);
      sponsorships = campusId == null
          ? const []
          : await repository.fetchSponsorships(campusId!);
      if (user != null) {
        favoriteIds = await repository.fetchFavoriteIds(user!.id);
      }
      error = null;
    } catch (e) {
      error = e.toString();
    }
    notifyListeners();
  }

  Future<void> search(String query) async {
    searching = true;
    notifyListeners();
    if (query.trim().isEmpty) {
      searchResults = const [];
      searching = false;
      notifyListeners();
      return;
    }
    final local = allPlaces
        .where((p) => p.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
    final external = <RovaPlace>[];
    external.addAll(await repository.searchGooglePlaces(
      query,
      lng: userLng ?? AppConfig.campusCenterLng,
      lat: userLat ?? AppConfig.campusCenterLat,
    ));
    external.addAll(await repository.searchMapbox(
      query,
      lng: userLng ?? AppConfig.campusCenterLng,
      lat: userLat ?? AppConfig.campusCenterLat,
    ));
    final merged = <String, RovaPlace>{};
    for (final place in [...local, ...external]) {
      merged['${place.name}-${place.lng}-${place.lat}'] = place;
    }
    searchResults = merged.values.toList();
    searching = false;
    notifyListeners();
  }

  void selectPlace(String? id) {
    selectedPlaceId = id;
    notifyListeners();
  }

  void setOrigin(RovaPlace? place) {
    originPlace = place;
    useCurrentLocationOrigin = false;
    notifyListeners();
  }

  void setDestination(RovaPlace? place) {
    destinationPlace = place;
    notifyListeners();
  }

  void useCurrentLocationAsOrigin(bool value) {
    useCurrentLocationOrigin = value;
    if (value) originPlace = null;
    notifyListeners();
  }

  Future<void> locateUser() async {
    locating = true;
    notifyListeners();
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        locating = false;
        notifyListeners();
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      userLng = position.longitude;
      userLat = position.latitude;
      showUserLocation = true;
    } catch (_) {}
    locating = false;
    notifyListeners();
  }

  Future<void> buildRoute() async {
    double? originLng;
    double? originLat;
    if (useCurrentLocationOrigin && userLng != null && userLat != null) {
      originLng = userLng;
      originLat = userLat;
    } else if (originPlace?.lng != null && originPlace?.lat != null) {
      originLng = originPlace!.lng;
      originLat = originPlace!.lat;
    }
    final destination = destinationPlace;
    if (originLng == null || originLat == null || destination?.lng == null || destination?.lat == null) {
      routeError = 'Choose both an origin and a destination.';
      notifyListeners();
      return;
    }
    routing = true;
    routeError = null;
    notifyListeners();
    final result = await repository.fetchRoute(
      originLng: originLng,
      originLat: originLat,
      destinationLng: destination!.lng!,
      destinationLat: destination.lat!,
    );
    if (result == null) {
      routeError = AppConfig.hasMapbox
          ? 'No walking route could be calculated for this campus.'
          : 'Add a Mapbox token to calculate routes.';
      route = null;
    } else {
      route = result;
    }
    routing = false;
    notifyListeners();
  }

  void clearRoute() {
    route = null;
    routeError = null;
    notifyListeners();
  }

  Future<void> toggleFavorite(String locationId) async {
    final user = this.user;
    if (user == null) return;
    final isFavorite = favoriteIds.contains(locationId);
    final next = Set<String>.from(favoriteIds);
    if (isFavorite) {
      next.remove(locationId);
    } else {
      next.add(locationId);
    }
    favoriteIds = next;
    notifyListeners();
    try {
      await repository.toggleFavorite(user.id, locationId, isFavorite);
    } catch (_) {
      favoriteIds = isFavorite ? (favoriteIds..add(locationId)) : (favoriteIds..remove(locationId));
      notifyListeners();
    }
  }

  Future<void> signIn(String email, String password) async {
    final c = repository.client;
    if (c == null) throw StateError('Supabase is not configured');
    await c.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signUp(String email, String password, String fullName) async {
    final c = repository.client;
    if (c == null) throw StateError('Supabase is not configured');
    await c.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName},
    );
  }

  Future<void> signOut() async {
    final c = repository.client;
    if (c == null) return;
    await c.auth.signOut();
  }

  Future<void> updateProfile({String? fullName}) async {
    final user = this.user;
    if (user == null) return;
    await repository.updateProfile(user.id, fullName: fullName);
    this.user = AppUser(
      id: user.id,
      fullName: fullName ?? user.fullName,
      avatarUrl: user.avatarUrl,
      role: user.role,
      status: user.status,
    );
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
  }

  Future<void> submitReport({
    required String type,
    required String details,
    String? locationId,
  }) async {
    final campusId = this.campusId;
    if (campusId == null) throw StateError('Campus data is not available');
    await repository.submitReport(
      campusId: campusId,
      type: type,
      details: details,
      locationId: locationId,
    );
  }

  Future<void> submitReview({
    required String locationId,
    required int rating,
    String? title,
    String? body,
    bool recommended = false,
  }) async {
    await repository.submitReview(
      locationId: locationId,
      rating: rating,
      title: title,
      body: body,
      recommended: recommended,
    );
    reviewSummaries = campusId == null
        ? reviewSummaries
        : await repository.fetchReviewSummaries(campusId!);
    notifyListeners();
  }

  Future<void> markOnboardingSeen() async {
    onboardingSeen = true;
    await _prefs?.setBool('onboarding_seen', true);
    notifyListeners();
  }

  Future<void> setAccessibilityMode(bool value) async {
    accessibilityMode = value;
    await _prefs?.setBool('accessibility_mode', value);
    notifyListeners();
  }

  Future<void> setPreferWalking(bool value) async {
    preferWalking = value;
    await _prefs?.setBool('prefer_walking', value);
    notifyListeners();
  }

  static double distanceMeters(double lng1, double lat1, double lng2, double lat2) {
    const r = 6371000.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLng = (lng2 - lng1) * math.pi / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * r * math.asin(math.sqrt(a));
  }
}
