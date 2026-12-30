import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'models/calculation.dart';
import 'providers/trip_provider.dart';
import 'routes/app_routes.dart';
import 'screens/calculator_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home/trip_home_screen.dart';
import 'services/history_service.dart';
import 'theme/app_theme.dart';

final tripdeskNavigatorKey = GlobalKey<NavigatorState>();

class TripdeskApp extends StatelessWidget {
  const TripdeskApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: tripdeskNavigatorKey,
      title: 'tripdesk',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const TripdeskStartupGate(),
      onGenerateRoute: (settings) {
        final provider =
            tripdeskNavigatorKey.currentContext?.read<TripProvider>();
        return AppRoutes.onGenerateRoute(settings, provider);
      },
    );
  }
}

class TripdeskStartupGate extends StatefulWidget {
  const TripdeskStartupGate({super.key});

  @override
  State<TripdeskStartupGate> createState() => _TripdeskStartupGateState();
}

class _TripdeskStartupGateState extends State<TripdeskStartupGate> {
  bool _initializing = true;
  bool _initialLoadSucceeded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitialData());
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;
    setState(() => _initializing = true);
    final result = await context.read<TripProvider>().loadData();
    if (!mounted) return;
    setState(() {
      _initializing = false;
      _initialLoadSucceeded =
          result.isSuccess || result.isPartial;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_initializing) return const _StartupLoadingScreen();
    if (!_initialLoadSucceeded) {
      return Consumer<TripProvider>(
        builder: (context, provider, _) => _StartupErrorScreen(
          message: provider.errorMessage ??
              'Saved trip data could not be loaded.',
          onRetry: _loadInitialData,
        ),
      );
    }
    return const TripdeskMainContent();
  }
}

class _StartupLoadingScreen extends StatelessWidget {
  const _StartupLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 420),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 20),
                  Text(
                    'Loading saved trip data...',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 420),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 48,
                      color: colors.error,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Trip data could not be loaded',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TripdeskMainContent extends StatefulWidget {
  const TripdeskMainContent({super.key});

  @override
  State<TripdeskMainContent> createState() => _TripdeskMainContentState();
}

class _TripdeskMainContentState extends State<TripdeskMainContent> {
  final HistoryService _historyService = HistoryService();
  int _selectedIndex = 0;
  List<RainCalculation> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final history = await _historyService.load();
    if (mounted) setState(() => _history = history);
  }

  Future<void> _saveCalculation(RainCalculation calculation) async {
    final history = [calculation, ..._history];
    setState(() => _history = history);
    await _historyService.save(history);
  }

  Future<void> _clearHistory() async {
    setState(() => _history = []);
    await _historyService.save([]);
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <Widget>[
      const TripHomeScreen(),
      CalculatorScreen(onSave: _saveCalculation),
      HistoryScreen(calculations: _history, onClear: _clearHistory),
      const GuideScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: destinations),
      bottomNavigationBar: SafeArea(
        top: false,
        child: SizedBox(
          height: 96,
          child: Row(
            children: [
              _NavButton(
                selected: _selectedIndex == 0,
                icon: Icons.home_outlined,
                selectedIcon: Icons.home,
                label: 'Home',
                onTap: () => setState(() => _selectedIndex = 0),
              ),
              _NavButton(
                selected: _selectedIndex == 1,
                icon: Icons.calculate_outlined,
                selectedIcon: Icons.calculate,
                label: 'Calculate',
                onTap: () => setState(() => _selectedIndex = 1),
              ),
              _NavButton(
                selected: _selectedIndex == 2,
                icon: Icons.history_outlined,
                selectedIcon: Icons.history,
                label: 'History',
                onTap: () => setState(() => _selectedIndex = 2),
              ),
              _NavButton(
                selected: _selectedIndex == 3,
                icon: Icons.menu_book_outlined,
                selectedIcon: Icons.menu_book,
                label: 'Guide',
                onTap: () => setState(() => _selectedIndex = 3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.selected,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected ? selectedIcon : icon,
                  size: 24,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: selected
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
