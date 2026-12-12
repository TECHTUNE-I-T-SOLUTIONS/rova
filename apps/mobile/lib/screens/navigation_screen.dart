import 'package:flutter/material.dart';

import '../models/rova_models.dart';
import '../state/rova_controller.dart';
import '../theme/rova_theme.dart';
import '../widgets/rova_map.dart';

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key, required this.controller});

  final RovaController controller;

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  final _searchController = TextEditingController();

  RovaController get c => widget.controller;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        return Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: RovaMap(
                  places: c.places,
                  selectedPlaceId: c.selectedPlaceId,
                  route: c.route,
                  showUserLocation: c.showUserLocation,
                  userLng: c.userLng,
                  userLat: c.userLat,
                  onPlaceTap: (id) => c.selectPlace(id),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(
                    children: [
                      _SearchBar(
                        controller: _searchController,
                        onChanged: c.search,
                        searching: c.searching,
                      ),
                      const SizedBox(height: 10),
                      if (c.selectedPlace != null)
                        _PlaceCard(
                          place: c.selectedPlace!,
                          controller: c,
                        ),
                      const Spacer(),
                      _RoutePanel(controller: c),
                    ],
                  ),
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: c.locating ? null : c.locateUser,
            icon: c.locating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_rounded),
            label: const Text('My location'),
          ),
        );
      },
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.searching,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 0,
      shadowColor: RovaColors.shadow,
      borderRadius: BorderRadius.circular(999),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: 'Search buildings, halls, gates...',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: searching
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : (controller.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        controller.clear();
                        onChanged('');
                      },
                    )),
        ),
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.place, required this.controller});

  final RovaPlace place;
  final RovaController controller;

  @override
  Widget build(BuildContext context) {
    final summary = controller.reviewSummaries[place.id];
    return Material(
      color: Colors.white,
      elevation: 6,
      shadowColor: RovaColors.shadow,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Color(place.color).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.place_rounded,
                    color: Color(place.color),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(place.name, style: Theme.of(context).textTheme.titleMedium),
                      Text(
                        place.categoryName ?? 'Campus place',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (summary != null)
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: RovaColors.amber, size: 16),
                      const SizedBox(width: 2),
                      Text(
                        summary.average.toStringAsFixed(1),
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ],
                  ),
              ],
            ),
            if (place.description != null && place.description!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(place.description!, style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => controller.setDestination(place),
                    icon: const Icon(Icons.flag_rounded, size: 18),
                    label: const Text('Go here'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      controller.setDestination(place);
                      controller.buildRoute();
                    },
                    icon: const Icon(Icons.directions_walk_rounded, size: 18),
                    label: const Text('Route'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutePanel extends StatelessWidget {
  const _RoutePanel({required this.controller});

  final RovaController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.route == null &&
        controller.routeError == null &&
        controller.destinationPlace == null) {
      return const SizedBox.shrink();
    }
    return Material(
      color: Colors.white,
      elevation: 8,
      shadowColor: RovaColors.shadow,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.route_rounded, color: RovaColors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    controller.destinationPlace?.name ?? 'Route',
                    style: Theme.of(context).textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: controller.clearRoute,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            if (controller.routing)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: LinearProgressIndicator(),
              )
            else if (controller.routeError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  controller.routeError!,
                  style: const TextStyle(color: RovaColors.coral, fontSize: 12),
                ),
              )
            else if (controller.route != null) ...[
              const SizedBox(height: 4),
              Text(
                '${(controller.route!.distanceMeters / 1000).toStringAsFixed(2)} km · '
                '${(controller.route!.durationSeconds / 60).ceil()} min walk · ${controller.route!.source}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (controller.route!.steps.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 96,
                  child: ListView.builder(
                    itemCount: controller.route!.steps.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${index + 1}. ',
                              style: const TextStyle(
                                color: RovaColors.blue,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                controller.route!.steps[index],
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<RovaPlace?>(
                    initialValue: controller.originPlace,
                    decoration: const InputDecoration(labelText: 'Origin'),
                    items: [
                      const DropdownMenuItem<RovaPlace?>(value: null, child: Text('Choose origin')),
                      ...controller.allPlaces.map(
                        (place) => DropdownMenuItem<RovaPlace?>(
                          value: place,
                          child: Text(place.name, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (value) => controller.setOrigin(value),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<RovaPlace?>(
                    initialValue: controller.destinationPlace,
                    decoration: const InputDecoration(labelText: 'Destination'),
                    items: [
                      const DropdownMenuItem<RovaPlace?>(value: null, child: Text('Choose destination')),
                      ...controller.allPlaces.map(
                        (place) => DropdownMenuItem<RovaPlace?>(
                          value: place,
                          child: Text(place.name, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (value) => controller.setDestination(value),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Checkbox(
                  value: controller.useCurrentLocationOrigin,
                  onChanged: (value) => controller.useCurrentLocationAsOrigin(value ?? false),
                ),
                const Text('Use my location as origin'),
                const Spacer(),
                FilledButton(
                  onPressed: controller.routing ? null : controller.buildRoute,
                  child: const Text('Show route'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
