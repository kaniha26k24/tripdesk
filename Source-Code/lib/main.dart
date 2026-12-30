import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/trip_provider.dart';

void main() {
  runApp(const TripdeskRoot());
}

class TripdeskRoot extends StatelessWidget {
  const TripdeskRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TripProvider(),
      child: const TripdeskApp(),
    );
  }
}
