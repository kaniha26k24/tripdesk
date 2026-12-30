import 'package:material_ui/material_ui.dart';

import '../../models/calculation.dart';
import '../../services/history_service.dart';
import '../calculator_screen.dart';

class RainwaterCalculatorRoute extends StatefulWidget {
  const RainwaterCalculatorRoute({super.key});

  @override
  State<RainwaterCalculatorRoute> createState() =>
      _RainwaterCalculatorRouteState();
}

class _RainwaterCalculatorRouteState
    extends State<RainwaterCalculatorRoute> {
  final HistoryService _history = HistoryService();
  List<RainCalculation> _calculations = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await _history.load();
    if (mounted) setState(() => _calculations = data);
  }

  Future<void> _save(RainCalculation calculation) async {
    final data = [calculation, ..._calculations];
    setState(() => _calculations = data);
    await _history.save(data);
  }

  @override
  Widget build(BuildContext context) {
    return CalculatorScreen(onSave: _save);
  }
}
