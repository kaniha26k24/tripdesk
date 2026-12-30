import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/trip_provider.dart';
import '../../routes/app_routes.dart';

class TripHomeScreen extends StatelessWidget {
  const TripHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('tripdesk')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.tripAdd),
        icon: const Icon(Icons.add),
        label: const Text('Add trip'),
      ),
      body: Consumer<TripProvider>(
        builder: (context, provider, _) {
          final trips = provider.trips;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Your trips',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                '${trips.length} saved trips',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 20),
              if (trips.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(Icons.route_outlined, size: 48),
                        const SizedBox(height: 12),
                        const Text(
                          'No trips yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Add your first trip to track toll, fuel, parking and other expenses.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...trips.map(
                  (trip) => Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      title: Text(trip.name),
                      subtitle: Text(
                        '${trip.origin} → ${trip.destination}\n'
                        '${trip.distanceKm.toStringAsFixed(1)} km',
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.tripDetails,
                        arguments: TripDetailsRouteArgs(tripId: trip.id),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.calculate_outlined),
                  title: const Text('Rainwater calculator'),
                  subtitle:
                      const Text('Existing rainwater planning tool'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.calculator),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
