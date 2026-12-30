import 'package:material_ui/material_ui.dart';

import '../models/calculation.dart';
import '../utils/date_formatter.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({
    super.key,
    required this.calculations,
    required this.onClear,
  });

  final List<RainCalculation> calculations;
  final Future<void> Function() onClear;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: calculations.isEmpty
          ? const Center(child: Text('No saved calculations'))
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: calculations.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, index) {
                final calculation = calculations[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: colors.primaryContainer,
                      foregroundColor: colors.onPrimaryContainer,
                      child: const Icon(Icons.water_drop),
                    ),
                    title: Text(
                      '${calculation.liters.toStringAsFixed(calculation.liters >= 1000 ? 0 : 1)} litres',
                    ),
                    subtitle: Text(
                      '${calculation.roofArea.toStringAsFixed(1)} m² roof · ${calculation.rainfall.toStringAsFixed(1)} mm rain',
                    ),
                    trailing: Text(
                      DateFormatter.format(calculation.createdAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: calculations.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: onClear,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Clear'),
            ),
    );
  }
}
