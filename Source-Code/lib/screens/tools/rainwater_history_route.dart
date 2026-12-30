import 'package:material_ui/material_ui.dart';

import '../../models/calculation.dart';
import '../../services/history_service.dart';
import '../history_screen.dart';

class RainwaterHistoryRoute extends StatefulWidget {
  const RainwaterHistoryRoute({super.key});

  @override
  State<RainwaterHistoryRoute> createState() =>
      _RainwaterHistoryRouteState();
}

class _RainwaterHistoryRouteState extends State<RainwaterHistoryRoute> {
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

  Future<void> _clear() async {
    setState(() => _calculations = []);
    await _history.save([]);
  }

  @override
  Widget build(BuildContext context) {
    return HistoryScreen(
      calculations: _calculations,
      onClear: _clear,
    );
  }
}
