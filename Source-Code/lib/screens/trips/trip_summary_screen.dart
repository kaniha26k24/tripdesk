import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/expense.dart';
import '../../providers/trip_provider.dart';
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
                        _formatPaise(total),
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
              ...ExpenseCategory.values.map(
                (category) {
                  final categoryTotal = totals[category] ?? 0;
                  final percentage =
                      provider.categoryPercentage(tripId, category);
                  return Card(
                    child: ListTile(
                      title: Text(category.name),
                      subtitle: Text(
                        '${percentage.toStringAsFixed(1)}%',
                      ),
                      trailing: Text(_formatPaise(categoryTotal)),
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
                        : '${_formatPaise(costKm.round())}/km',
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
                        : _formatPaise(highest.amountPaise),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatPaise(int paise) {
    final rupees = paise ~/ 100;
    final fraction = paise % 100;
    return '₹$rupees.${fraction.toString().padLeft(2, '0')}';
  }
}
