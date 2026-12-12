import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/rova_models.dart';
import '../state/rova_controller.dart';
import '../theme/rova_theme.dart';

class HotspotsScreen extends StatefulWidget {
  const HotspotsScreen({super.key, required this.controller});

  final RovaController controller;

  @override
  State<HotspotsScreen> createState() => _HotspotsScreenState();
}

class _HotspotsScreenState extends State<HotspotsScreen> {
  String? _category;

  RovaController get c => widget.controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final hotspots = c.hotspotsFor(_category);
        return Scaffold(
          appBar: AppBar(title: const Text('Popular hotspots')),
          body: Column(
            children: [
              SizedBox(
                height: 46,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('All'),
                        selected: _category == null,
                        onSelected: (_) => setState(() => _category = null),
                      ),
                    ),
                    ...c.categories.map(
                      (category) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(category.name),
                          selected: _category == category.slug,
                          onSelected: (_) =>
                              setState(() => _category = category.slug),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: hotspots.isEmpty
                    ? const Center(child: Text('No verified hotspots yet.'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: hotspots.length + (c.sponsorships.isNotEmpty ? 1 : 0),
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          if (c.sponsorships.isNotEmpty && index == 0) {
                            return _SponsoredCard(
                              sponsorship: c.sponsorships.first,
                              place: c.allPlaces.firstWhere(
                                (p) => p.id == c.sponsorships.first.locationId,
                                orElse: () => hotspots.first,
                              ),
                            );
                          }
                          final place = hotspots[index - (c.sponsorships.isNotEmpty ? 1 : 0)];
                          return _HotspotCard(place: place, controller: c);
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SponsoredCard extends StatelessWidget {
  const _SponsoredCard({required this.sponsorship, required this.place});

  final SponsoredPlacement sponsorship;
  final RovaPlace place;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.campaign_rounded, color: RovaColors.amber),
        title: Text(sponsorship.label),
        subtitle: Text(place.name),
        trailing: TextButton(
          onPressed: () async {
            if (sponsorship.destinationUrl != null) {
              await launchUrl(Uri.parse(sponsorship.destinationUrl!));
            }
          },
          child: const Text('Visit'),
        ),
      ),
    );
  }
}

class _HotspotCard extends StatefulWidget {
  const _HotspotCard({required this.place, required this.controller});

  final RovaPlace place;
  final RovaController controller;

  @override
  State<_HotspotCard> createState() => _HotspotCardState();
}

class _HotspotCardState extends State<_HotspotCard> {
  List<LocationReview> _reviews = const [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _reviews = await widget.controller.repository.fetchReviews(widget.place.id);
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.controller.reviewSummaries[widget.place.id];
    final average = summary?.average ?? (_reviews.isEmpty ? 0 : _reviews.map((r) => r.rating).reduce((a, b) => a + b) / _reviews.length);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.place.imageUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  widget.place.imageUrl!,
                  height: 110,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.place.name, style: Theme.of(context).textTheme.titleMedium),
                      Text(widget.place.categoryName ?? 'Campus place', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: RovaColors.amber, size: 18),
                    const SizedBox(width: 2),
                    Text(average.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(' (${_reviews.length})', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ],
            ),
            if (widget.place.addressDescription != null) ...[
              const SizedBox(height: 6),
              Text(widget.place.addressDescription!, style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                if (widget.place.accessibilityInfo?['wheelchair'] == true)
                  const Chip(label: Text('Accessible')),
                if (_reviews.any((r) => r.recommended))
                  const Chip(label: Text('Recommended')),
              ],
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(),
              )
            else if (_reviews.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                _reviews.first.body ?? _reviews.first.title ?? 'No written review.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      widget.controller.setDestination(widget.place);
                      widget.controller.buildRoute();
                    },
                    icon: const Icon(Icons.directions_walk_rounded, size: 18),
                    label: const Text('Route'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _showReviewDialog(context),
                    icon: const Icon(Icons.rate_review_rounded, size: 18),
                    label: const Text('Review'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showReviewDialog(BuildContext context) async {
    final title = TextEditingController();
    final body = TextEditingController();
    int rating = 5;
    bool recommended = true;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Review ${widget.place.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: rating,
                items: List.generate(
                  5,
                  (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1} stars')),
                ),
                onChanged: (value) => setDialogState(() => rating = value ?? 5),
              ),
              TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
              TextField(
                controller: body,
                decoration: const InputDecoration(labelText: 'Review'),
                maxLines: 3,
              ),
              SwitchListTile(
                value: recommended,
                onChanged: (value) => setDialogState(() => recommended = value),
                title: const Text('Recommend this place'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                await widget.controller.submitReview(
                  locationId: widget.place.id,
                  rating: rating,
                  title: title.text.trim().isEmpty ? null : title.text.trim(),
                  body: body.text.trim().isEmpty ? null : body.text.trim(),
                  recommended: recommended,
                );
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }
}
