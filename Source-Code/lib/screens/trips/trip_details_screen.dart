import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/expense.dart';
import '../../providers/trip_provider.dart';
import '../../routes/app_routes.dart';
import '../../utils/date_formatter.dart';
import '../../utils/money_formatter.dart';
import '../invalid_route_screen.dart';

class TripDetailsScreen extends StatefulWidget {
  const TripDetailsScreen({super.key, required this.tripId});

  final String tripId;

  @override
  State<TripDetailsScreen> createState() => _TripDetailsScreenState();
}

class _TripDetailsScreenState extends State<TripDetailsScreen> {
  ExpenseCategory? _category;

  @override
  Widget build(BuildContext context) {
    return Consumer<TripProvider>(
      builder: (context, provider, _) {
        final trip = provider.trips.where(
              (item) => item.id == widget.tripId,
            ).firstOrNull;
        if (trip == null) {
          return const InvalidRouteScreen(
            message: 'This trip no longer exists.',
          );
        }
        final allExpenses = provider.expenses
            .where((item) => item.tripId == widget.tripId)
            .toList();
        final expenses = _category == null
            ? allExpenses
            : allExpenses
                .where((item) => item.category == _category)
                .toList();
        final totalPaise = provider.tripTotalPaise(widget.tripId);
        final costPerKm =
            provider.costPerKilometrePaise(widget.tripId);
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 96,
            title: Text(
              trip.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                tooltip: 'Edit trip',
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.tripEdit,
                  arguments:
                      TripEditRouteArgs(tripId: widget.tripId),
                ),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Trip summary',
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.tripSummary,
                  arguments:
                      TripSummaryRouteArgs(tripId: widget.tripId),
                ),
                icon: const Icon(Icons.analytics_outlined),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.expenseAdd,
              arguments:
                  ExpenseEditRouteArgs(tripId: widget.tripId),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Add expense'),
          ),
          body: SafeArea(
            child: ListView(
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
                              value:
                                  MoneyFormatter.fromPaise(totalPaise),
                            ),
                            _SummaryItem(
                              label: 'Cost per km',
                              value: costPerKm == null
                                  ? 'Unavailable'
                                  : '${MoneyFormatter.fromPaise(costPerKm.round())}/km',
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${trip.distanceKm.toStringAsFixed(1)} km • '
                          '${DateFormatter.format(trip.startDate)}',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _category == null,
                      materialTapTargetSize:
                          MaterialTapTargetSize.padded,
                      onSelected: (_) =>
                          setState(() => _category = null),
                    ),
                    ...ExpenseCategory.values.map(
                      (category) => ChoiceChip(
                        label: Text(_categoryName(category)),
                        selected: _category == category,
                        materialTapTargetSize:
                            MaterialTapTargetSize.padded,
                        onSelected: (_) =>
                            setState(() => _category = category),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Expenses',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                if (allExpenses.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('No expenses yet.'),
                    ),
                  )
                else if (expenses.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('No expenses in this category.'),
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
                      confirmDismiss: (_) async {
                        final result = await provider.deleteExpense(
                          expense.id,
                          tripId: widget.tripId,
                        );
                        if (!context.mounted) return false;
                        if (result.isFailure) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Could not delete expense: ${result.message}',
                              ),
                            ),
                          );
                          return false;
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
                        return true;
                      },
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading:
                              Icon(_categoryIcon(expense.category)),
                          title: Text(
                            MoneyFormatter.fromPaise(expense.amountPaise),
                          ),
                          subtitle: Text(
                            '${expense.category.name} • '
                            '${DateFormatter.format(expense.date)}',
                          ),
                          onTap: () => Navigator.pushNamed(
                            context,
                            AppRoutes.expenseEdit,
                            arguments: ExpenseEditRouteArgs(
                              tripId: widget.tripId,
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
                                    tripId: widget.tripId,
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
                  onPressed: () =>
                      _deleteTrip(context, provider, trip.name),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete trip and expenses'),
                ),
              ],
            ),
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
        content: Text('Delete "$name" and all of its expenses?'),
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
    final result = await provider.deleteTrip(widget.tripId);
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
          'Delete this ${MoneyFormatter.fromPaise(amountPaise)} expense?',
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
      tripId: widget.tripId,
    );
    if (!context.mounted) return;
    if (result.isFailure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete expense: ${result.message}')),
      );
      return;
    }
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
