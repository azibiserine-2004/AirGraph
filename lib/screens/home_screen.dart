import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../sample_data.dart';
import '../widgets/common.dart';
import '../widgets/graph_canvas.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.onNavigate, super.key});
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeading(
            eyebrow: 'LES CONNAISSANCES PRENNENT FORME',
            title: 'Bienvenue sur AirGraph',
            subtitle:
                'Votre terrain d’exploration des graphes conceptuels et du raisonnement.',
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: AirColors.sky,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD8E7FA)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final copy = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'CONNECTEZ LES IDÉES. ÉLARGISSEZ LES HORIZONS.',
                      style: TextStyle(
                        color: Color(0xFF57769F),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Comprendre.\nConstruire. Explorer.',
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            fontSize: constraints.maxWidth < 650 ? 38 : 46,
                          ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Donnez du sens aux connaissances du transport aérien. '
                      'Représentez-les, transformez-les et faites-les raisonner.',
                      style: TextStyle(color: Color(0xFF657E9F), height: 1.7),
                    ),
                    const SizedBox(height: 22),
                    ElevatedButton.icon(
                      onPressed: () => onNavigate(2),
                      icon: const Icon(Icons.account_tree_outlined),
                      label: const Text('Créer mon premier graphe'),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Sans compte. Stockage local. À votre rythme.',
                      style: TextStyle(color: AirColors.muted, fontSize: 12),
                    ),
                  ],
                );
                final graph = SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Une phrase, des connexions.',
                        style: TextStyle(color: AirColors.muted, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      GraphCanvas(graph: reservationGraph(), height: 310),
                    ],
                  ),
                );
                if (constraints.maxWidth < 850) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [copy, const SizedBox(height: 28), graph],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: copy),
                    const SizedBox(width: 35),
                    Expanded(child: graph),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 34),
          Text(
            'Tout AirGraph, du graphe au raisonnement',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Construisez, projetez, transformez et formalisez vos connaissances.',
            style: TextStyle(color: AirColors.muted),
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns = width > 1050
                  ? 4
                  : width > 620
                      ? 2
                      : 1;
              const gap = 15.0;
              final itemWidth = (width - gap * (columns - 1)) / columns;
              final features = [
                (
                  'Représentation',
                  'Construisez concepts, relations et arcs numérotés.',
                  Icons.account_tree_outlined,
                  2,
                ),
                (
                  'Projection',
                  'Retrouvez une structure dans un graphe de connaissances.',
                  Icons.join_inner_outlined,
                  3,
                ),
                (
                  'Transformations',
                  'Généralisez, spécialisez, joignez et simplifiez.',
                  Icons.alt_route,
                  4,
                ),
                (
                  'Traduction logique',
                  'Obtenez une formule du premier ordre exacte.',
                  Icons.functions,
                  5,
                ),
                (
                  'Raisonnement',
                  'Déduction, résolution, abduction et induction.',
                  Icons.psychology_outlined,
                  6,
                ),
                (
                  'Apprendre',
                  'Sept leçons visuelles et progressives.',
                  Icons.menu_book_outlined,
                  1,
                ),
                (
                  'Exercices',
                  'Évaluez vos acquis avec correction.',
                  Icons.fact_check_outlined,
                  7,
                ),
              ];
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final feature in features)
                    SizedBox(
                      width: itemWidth,
                      child: _FeatureCard(
                        title: feature.$1,
                        description: feature.$2,
                        icon: feature.$3,
                        onTap: () => onNavigate(feature.$4),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 30),
        ],
      );
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });
  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color: AirColors.sky,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, color: AirColors.blue, size: 22),
                ),
                const SizedBox(height: 20),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(description),
                const SizedBox(height: 18),
                const Divider(),
                const Row(
                  children: [
                    Text(
                      'Explorer',
                      style: TextStyle(
                        color: AirColors.blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Spacer(),
                    Icon(Icons.arrow_forward, size: 17, color: AirColors.blue),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}
