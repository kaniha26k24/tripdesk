import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/expense.dart';
import '../../models/trip.dart';
import '../../providers/trip_provider.dart';
import '../../utils/date_formatter.dart';
import '../../utils/money_formatter.dart';
import '../../utils/trip_share_text.dart';
import '../invalid_route_screen.dart';

typedef ShareTextCallback = Future<ShareResult> Function(ShareParams);

class TripSummaryScreen extends StatefulWidget {
  const TripSummaryScreen({
    super.key,
    required this.tripId,
    this.shareText,
  });

  final String tripId;
  final ShareTextCallback? shareText;

  @override
  State<TripSummaryScreen> createState() => _TripSummaryScreenState();
}

class _TripSummaryScreenState extends State<TripSummaryScreen> {
  bool _sharing = false;

  Future<ShareResult> _defaultShare(ShareParams params) =>
      SharePlus.instance.share(params);

  Future<void> _share(
    BuildContext context,
    TripProvider provider,
    Trip trip,
  ) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await (widget.shareText ?? _defaultShare)(
        ShareParams(
          text: TripShareText.build(trip, provider),
          title: 'Tripdesk trip summary',
        ),
      );
      if (!mounted) return;
      setState(() => _sharing = false);
      final message = switch (result.status) {
        ShareResultStatus.success => 'Share platform reported success.',
        ShareResultStatus.dismissed => 'Share sheet dismissed.',
        ShareResultStatus.unavailable =>
          'The platform did not report whether sharing succeeded.',
      };
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _sharing = false);
      messenger.showSnackBar(
        SnackBar(content: Text('Could not share: $error')),
      );
    }
  }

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
        final total = provider.tripTotalPaise(widget.tripId);
        final totals = provider.categoryTotals(widget.tripId);
        final highest = provider.highestExpense(widget.tripId);
        final costKm =
            provider.costPerKilometrePaise(widget.tripId);
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 96,
            title: Text(
              '${trip.name} summary',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                tooltip: 'Share trip summary',
                onPressed: _sharing
                    ? null
                    : () => _share(context, provider, trip),
                icon: _sharing
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.share_outlined),
              ),
            ],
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
                          '${provider.expenseCount(widget.tripId)} expenses',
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
                        provider.categoryPercentage(widget.tripId, category);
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
                                    color:
                                        Theme.of(context).colorScheme.primary,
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
                                  Flexible(
                                    child: Text(
                                      MoneyFormatter.fromPaise(categoryTotal),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.right,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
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
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 12,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Cost per kilometre',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          costKm == null
                              ? 'Unavailable'
                              : '${MoneyFormatter.fromPaise(costKm.round())}/km',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Highest expense',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          highest == null
                              ? 'No expenses'
                              : '${_categoryName(highest.category)} • '
                                  '${MoneyFormatter.fromPaise(highest.amountPaise)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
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
