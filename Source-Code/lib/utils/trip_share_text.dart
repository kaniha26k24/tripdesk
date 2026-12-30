import '../models/expense.dart';
import '../models/trip.dart';
import '../providers/trip_provider.dart';
import 'date_formatter.dart';
import 'money_formatter.dart';

abstract final class TripShareText {
  static String build(Trip trip, TripProvider provider) {
    final total = provider.tripTotalPaise(trip.id);
    final totals = provider.categoryTotals(trip.id);
    final costKm = provider.costPerKilometrePaise(trip.id);
    final highest = provider.highestExpense(trip.id);
    final count = provider.expenseCount(trip.id);
    final lines = <String>[
      'Tripdesk trip summary',
      '',
      'Trip: ${trip.name}',
      'Route: ${trip.origin} → ${trip.destination}',
      'Date: ${DateFormatter.format(trip.startDate)}',
      'Distance: ${trip.distanceKm.toStringAsFixed(1)} km',
      'Expenses: $count',
      'Total: ${MoneyFormatter.fromPaise(total)}',
      '',
      'Category breakdown',
      ...ExpenseCategory.values.map((category) {
        final categoryTotal = totals[category] ?? 0;
        final percentage =
            provider.categoryPercentage(trip.id, category);
        return '${_categoryName(category)}: '
            '${MoneyFormatter.fromPaise(categoryTotal)} '
            '(${percentage.toStringAsFixed(1)}%)';
      }),
      '',
      'Cost per kilometre: ${costKm == null ? 'Unavailable' : '${MoneyFormatter.fromPaise(costKm.round())}/km'}',
      'Highest expense: ${highest == null ? 'None' : '${_categoryName(highest.category)} — ${MoneyFormatter.fromPaise(highest.amountPaise)}'}',
    ];
    return lines.join('\n');
  }

  static String _categoryName(ExpenseCategory category) {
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
