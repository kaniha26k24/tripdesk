import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/expense.dart';
import '../../providers/trip_provider.dart';
import '../../routes/app_routes.dart';
import '../invalid_route_screen.dart';

class TripDetailsScreen extends StatelessWidget {
  const TripDetailsScreen({super.key, required this.tripId});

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
        final expenses =
            provider.expenses.where((item) => item.tripId == tripId).toList();
        final totalPaise = provider.tripTotalPaise(tripId);
        final costPerKm = provider.costPerKilometrePaise(tripId);
        return Scaffold(
          appBar: AppBar(
            title: Text(trip.name),
            actions: [
              IconButton(
                tooltip: 'Edit trip',
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.tripEdit,
                  arguments: TripEditRouteArgs(tripId: tripId),
                ),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Trip summary',
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.tripSummary,
                  arguments: TripSummaryRouteArgs(tripId: tripId),
                ),
                icon: const Icon(Icons.analytics_outlined),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.expenseAdd,
              arguments: ExpenseEditRouteArgs(tripId: tripId),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Add expense'),
          ),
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
                        '${trip.origin} → ${trip.destination}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 20,
                        runSpacing: 12,
                        children: [
                          _SummaryItem(
                            label: 'Total expense',
                            value: _formatPaise(totalPaise),
                          ),
                          _SummaryItem(
                            label: 'Cost per km',
                            value: costPerKm == null
                                ? 'Unavailable'
                                : '${_formatPaise(costPerKm.round())}/km',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${trip.distanceKm.toStringAsFixed(1)} km • '
                        '${trip.startDate.day}/${trip.startDate.month}/${trip.startDate.year}',
                      ),
                    ],
              ),
              ),
              ),
              const SizedBox(height: 20),
              Text(
                'Expenses',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              if (expenses.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('No expenses yet.'),
                  ),
                )
              else
                for (final expense in expenses)
                  Dismissible(
                    key: ValueKey(expense.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      color: Theme.of(context).colorScheme.error,
                      child: Icon(
                        Icons.delete_outline,
                        color: Theme.of(context).colorScheme.onError,
                      ),
                    ),
                    onDismissed: (_) async {
                      final result = await provider.deleteExpense(
                        expense.id,
                        tripId: tripId,
                      );
                      if (!context.mounted) return;
                      if (result.isFailure) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Could not delete expense: ${result.message}',
                            ),
                          ),
                        );
                        return;
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Expense deleted'),
                          action: SnackBarAction(
                            label: 'Undo',
                            onPressed: () async {
                              final undoResult =
                                  await provider.undoDeleteExpense();
                              if (!context.mounted) return;
                              if (undoResult.isFailure) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Undo failed: ${undoResult.message}',
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      );
                    },
                    child: Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                      leading: Icon(_categoryIcon(expense.category)),
                      title: Text(_formatPaise(expense.amountPaise)),
                      subtitle: Text(
                        '${expense.category.name} • '
                        '${expense.date.day}/${expense.date.month}/${expense.date.year}',
                      ),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.expenseEdit,
                        arguments: ExpenseEditRouteArgs(
                          tripId: tripId,
                          expenseId: expense.id,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit expense',
                            onPressed: () => Navigator.pushNamed(
                              context,
                              AppRoutes.expenseEdit,
                              arguments: ExpenseEditRouteArgs(
                                tripId: tripId,
                                expenseId: expense.id,
                              ),
                            ),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Delete expense',
                            onPressed: () => _deleteExpense(
                              context,
                              provider,
                              expense.id,
                              expense.amountPaise,
                            ),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => _deleteTrip(context, provider, trip.name),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete trip and expenses'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _deleteTrip(
    BuildContext context,
    TripProvider provider,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete trip?'),
        content: Text(
          'Delete "$name" and all of its expenses?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await provider.deleteTrip(tripId);
    if (!context.mounted) return;
    if (result.isFailure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      return;
    }
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  Future<void> _deleteExpense(
    BuildContext context,
    TripProvider provider,
    String expenseId,
    int amountPaise,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text(
          'Delete this ${_formatPaise(amountPaise)} expense?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await provider.deleteExpense(
      expenseId,
      tripId: tripId,
    );
    if (!context.mounted) return;
    if (result.isFailure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete expense: ${result.message}')),
      );
      return;
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Expense deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            final undoResult = await provider.undoDeleteExpense();
            if (!context.mounted) return;
            if (undoResult.isFailure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Undo failed: ${undoResult.message}'),
                ),
              );
            }
          },
        ),
      ),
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

  String _formatPaise(int paise) {
    final rupees = paise ~/ 100;
    final remainder = paise % 100;
    return '₹$rupees.${remainder.toString().padLeft(2, '0')}';
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}
