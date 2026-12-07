# ROVA Mobile

[![Flutter](https://img.shields.io/badge/Flutter-3.x-blue.svg)](https://flutter.dev)
[![Supabase](https://img.shields.io/badge/Supabase-Backend-green.svg)](https://supabase.com)
[![Mapbox](https://img.shields.io/badge/Mapbox-Maps-blueviolet.svg)](https://mapbox.com)
[![Codemagic CI/CD](https://img.shields.io/badge/CI%2FCD-Codemagic-orange.svg)](https://codemagic.io)

ROVA Mobile is the official Flutter client for the ROVA campus navigation and discovery platform. It provides real-time interactive mapping, campus hotspot exploration, turn-by-turn navigation, user authentication, profile management, and feedback reporting.

---

## Features & Screens

1. **Interactive Campus Map (`RovaMap`)**: Powered by Mapbox Maps SDK for smooth vector rendering, custom markers, and location tracking.
2. **Hotspots Discovery (`HotspotsScreen`)**: Browse academic buildings, dining halls, libraries, and student amenities with live status and details.
3. **Turn-by-Turn Navigation (`NavigationScreen`)**: Route finding and step-by-step guidance across campus locations.
4. **User Profile & Auth (`ProfileScreen`)**: Secure authentication backed by Supabase Auth with Row Level Security (RLS).
5. **Feedback & Reporting (`FeedbackScreen`)**: Submit campus navigation reports, feature requests, or issue tickets.
6. **Shell Navigation (`ShellScreen`)**: Seamless bottom-navigation shell uniting all primary modules.

---

## Project Structure

```text
lib/
├── config/         # App configuration & environment constants
├── data/           # Repository and Supabase/Mapbox data services
├── models/         # Data models and entities
├── screens/        # Feature screens (Map, Hotspots, Navigation, Profile, Feedback)
├── state/          # State management (Controller & InheritedScope)
├── theme/          # Material design system & custom ROVA theme
└── widgets/        # Reusable UI components & map wrappers
```

---

## Local Development Setup

### Prerequisites
* Flutter SDK (3.x+)
* Android SDK & Java 17 / 21
* Supabase & Mapbox credentials

### Quick Start (Windows / macOS)
```powershell
# 1. Install dependencies
flutter pub get

# 2. Run the application
flutter run
```

---

## Cloud CI/CD with Codemagic

This repository includes a `codemagic.yaml` pipeline configured for automated cloud builds and APK generation on Codemagic, eliminating local hardware bottlenecks.

1. Connect your GitHub repository (`https://github.com/TECHTUNE-I-T-SOLUTIONS/rova.git`) to Codemagic.
2. Configure environment variables (`SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `MAPBOX_ACCESS_TOKEN`) in Codemagic app settings.
3. Trigger a new build to automatically generate your debug/release APK artifacts.

---

## License

Copyright © 2026 TECHTUNE I.T. SOLUTIONS. All rights reserved.
