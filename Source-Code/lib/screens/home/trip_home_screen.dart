import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/trip.dart';
import '../../providers/trip_provider.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_spacing.dart';

class TripHomeScreen extends StatelessWidget {
  const TripHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('tripdesk'),
        actions: [
          IconButton(
            tooltip: 'Add trip',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.tripAdd),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.tripAdd),
        icon: const Icon(Icons.add),
        label: const Text('Add trip'),
      ),
      body: Consumer<TripProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.hasError) {
            return _HomeError(
              message: provider.errorMessage ??
                  'Saved trips could not be loaded.',
              onRetry: () => provider.loadData(),
            );
          }
          final trips = List.of(provider.trips)
            ..sort((a, b) => b.startDate.compareTo(a.startDate));
          return LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 360;
              final horizontal = compact
                  ? AppSpacing.lg
                  : AppSpacing.xxl;
              return ListView(
                padding: EdgeInsets.fromLTRB(
                  horizontal,
                  AppSpacing.xl,
                  horizontal,
                  AppSpacing.xxxl,
                ),
                children: [
                  Text(
                    'Your trips',
                    style:
                        Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '${trips.length} saved trips',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  if (trips.isEmpty)
                    const _EmptyTrips()
                  else
                    ...trips.map(
                      (trip) => _TripCard(
                        trip: trip,
                        totalPaise: provider.tripTotalPaise(trip.id),
                        compact: compact,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.calculate_outlined),
                      title: const Text('Rainwater calculator'),
                      subtitle:
                          const Text('Existing rainwater planning tool'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.calculator,
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.trip,
    required this.totalPaise,
    required this.compact,
  });

  final Trip trip;
  final int totalPaise;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final date =
        '${trip.startDate.day}/${trip.startDate.month}/${trip.startDate.year}';
    final total = _formatPaise(totalPaise);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.large),
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.tripDetails,
          arguments: TripDetailsRouteArgs(tripId: trip.id),
        ),
        child: Padding(
          padding: EdgeInsets.all(compact ? AppSpacing.lg : AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      trip.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    total,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                '${trip.origin} → ${trip.destination}',
                maxLines: compact ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.sm,
                children: [
                  _InfoChip(
                    icon: Icons.calendar_today_outlined,
                    label: date,
                  ),
                  _InfoChip(
                    icon: Icons.route_outlined,
                    label: '${trip.distanceKm.toStringAsFixed(1)} km',
                  ),
                  _InfoChip(
                    icon: Icons.receipt_long_outlined,
                    label: total,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatPaise(int paise) {
    final rupees = paise ~/ 100;
    final fraction = paise % 100;
    return '₹$rupees.${fraction.toString().padLeft(2, '0')}';
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 18,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _EmptyTrips extends StatelessWidget {
  const _EmptyTrips();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxxl),
        child: Column(
          children: [
            const Icon(Icons.route_outlined, size: 48),
            const SizedBox(height: AppSpacing.md),
            Text(
              'No trips yet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Add your first trip to track toll, fuel, parking and other expenses.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xxl),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.tripAdd),
              icon: const Icon(Icons.add),
              label: const Text('Add trip'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeError extends StatelessWidget {
  const _HomeError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Trips could not be loaded',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xxl),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
