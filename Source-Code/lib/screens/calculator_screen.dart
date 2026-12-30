import 'package:material_ui/material_ui.dart';

import '../models/calculation.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key, required this.onSave});

  final Future<void> Function(RainCalculation) onSave;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _areaController = TextEditingController();
  final _rainfallController = TextEditingController();
  final _coefficientController = TextEditingController(text: '0.85');
  RainCalculation? _result;
  bool _saving = false;

  @override
  void dispose() {
    _areaController.dispose();
    _rainfallController.dispose();
    _coefficientController.dispose();
    super.dispose();
  }

  String? _positiveNumber(String? value, String label) {
    final number = double.tryParse(value ?? '');
    if (number == null || number <= 0) return 'Enter a valid $label';
    return null;
  }

  Future<void> _calculate() async {
    if (!_formKey.currentState!.validate()) return;
    final area = double.parse(_areaController.text);
    final rainfall = double.parse(_rainfallController.text);
    final coefficient = double.parse(_coefficientController.text);
    if (coefficient > 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Runoff coefficient must be 1.0 or less')),
      );
      return;
    }
    final liters = area * rainfall * coefficient;
    final calculation = RainCalculation(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      createdAt: DateTime.now(),
      roofArea: area,
      rainfall: rainfall,
      runoffCoefficient: coefficient,
      liters: liters,
    );
    setState(() => _result = calculation);
    setState(() => _saving = true);
    await widget.onSave(calculation);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Rainwater calculator')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Estimate collection',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Use one rainfall event or enter annual rainfall for a yearly estimate.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _areaController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Roof area',
                    hintText: 'e.g. 100',
                    suffixText: 'm²',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _positiveNumber(value, 'roof area'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _rainfallController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Rainfall',
                    hintText: 'e.g. 25',
                    suffixText: 'mm',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _positiveNumber(value, 'rainfall'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _coefficientController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Runoff coefficient',
                    hintText: '0.85',
                    suffixText: '0–1',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _positiveNumber(value, 'coefficient'),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Typical: metal roof 0.90, tile 0.85, concrete 0.80',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving ? null : _calculate,
            icon: const Icon(Icons.calculate),
            label: Text(_saving ? 'Saving...' : 'Calculate and save'),
          ),
          if (_result != null) ...[
            const SizedBox(height: 24),
            Card(
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    Text(
                      'Estimated collection',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${_result!.liters.toStringAsFixed(_result!.liters >= 1000 ? 0 : 1)} L',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${_result!.roofArea.toStringAsFixed(1)} m² × ${_result!.rainfall.toStringAsFixed(1)} mm × ${_result!.runoffCoefficient.toStringAsFixed(2)} runoff',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: colors.onPrimaryContainer),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
