import 'package:material_ui/material_ui.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Water guide')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Rainwater harvesting basics',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 20),
          _GuideCard(
            icon: Icons.calculate_outlined,
            title: 'How the estimate works',
            text: 'Collection litres = roof area (m²) × rainfall (mm) × runoff coefficient. One millimetre over one square metre produces one litre.',
            color: colors.primaryContainer,
          ),
          const SizedBox(height: 12),
          _GuideCard(
            icon: Icons.home_work_outlined,
            title: 'Choose a coefficient',
            text: 'Use 0.90 for metal, 0.85 for tile, or 0.80 for concrete. Lower values allow for splash, leakage, and surface losses.',
            color: colors.secondaryContainer,
          ),
          const SizedBox(height: 12),
          _GuideCard(
            icon: Icons.cleaning_services_outlined,
            title: 'Keep the system clean',
            text: 'Clear gutters and roof debris regularly. Fit leaf screens and first-flush diverters before water reaches storage.',
            color: colors.tertiaryContainer,
          ),
          const SizedBox(height: 12),
          _GuideCard(
            icon: Icons.health_and_safety_outlined,
            title: 'Use water safely',
            text: 'Roof rainwater may need filtration and disinfection before drinking. Use untreated stored water only for irrigation or cleaning.',
            color: colors.errorContainer,
          ),
        ],
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(text),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
