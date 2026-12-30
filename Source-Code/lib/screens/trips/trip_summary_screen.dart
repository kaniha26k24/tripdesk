import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/expense.dart';
import '../../providers/trip_provider.dart';
import '../../utils/date_formatter.dart';
import '../../utils/money_formatter.dart';
import '../invalid_route_screen.dart';

class TripSummaryScreen extends StatelessWidget {
  const TripSummaryScreen({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context) {
    return Consumer<TripProvider>(
      builder: (context, provider, _) {
        final trip = provider.trips.where(
              (item) => item.id == tripId,
            ).firstOrNull;
        if (trip == null) {
          return const InvalidRouteScreen(
            message: 'This trip no longer exists.',
          );
        }
        final total = provider.tripTotalPaise(tripId);
        final totals = provider.categoryTotals(tripId);
        final highest = provider.highestExpense(tripId);
        final costKm = provider.costPerKilometrePaise(tripId);
        return Scaffold(
          appBar: AppBar(title: Text('${trip.name} summary')),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Trip total',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        MoneyFormatter.fromPaise(total),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${provider.expenseCount(tripId)} expenses',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${trip.origin} → ${trip.destination}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${DateFormatter.format(trip.startDate)} • '
                        '${trip.distanceKm.toStringAsFixed(1)} km',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Category totals',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              ...ExpenseCategory.values.map(
                (category) {
                  final categoryTotal = totals[category] ?? 0;
                  final percentage =
                      provider.categoryPercentage(tripId, category);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  _categoryIcon(category),
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    _categoryName(category),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                                Text(
                                  MoneyFormatter.fromPaise(categoryTotal),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            LinearProgressIndicator(
                              value: percentage / 100,
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${percentage.toStringAsFixed(1)}%',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  title: const Text('Cost per kilometre'),
                  trailing: Text(
                    costKm == null
                        ? 'Unavailable'
                        : '${MoneyFormatter.fromPaise(costKm.round())}/km',
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  title: const Text('Highest expense'),
                  subtitle: highest == null
                      ? const Text('No expenses')
                      : Text(highest.category.name),
                  trailing: Text(
                    highest == null
                        ? '-'
                        : MoneyFormatter.fromPaise(highest.amountPaise),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _categoryIcon(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.toll:
        return Icons.toll;
      case ExpenseCategory.fuel:
        return Icons.local_gas_station;
      case ExpenseCategory.parking:
        return Icons.local_parking;
      case ExpenseCategory.other:
        return Icons.receipt_long;
    }
  }

  String _categoryName(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.toll:
        return 'Toll';
      case ExpenseCategory.fuel:
        return 'Fuel';
      case ExpenseCategory.parking:
        return 'Parking';
      case ExpenseCategory.other:
        return 'Other';
    }
  }
}
