import 'package:material_ui/material_ui.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

import '../domain.dart';
import '../sample_data.dart';
import '../widgets/common.dart';
import '../widgets/graph_editor.dart';

class ProjectionScreen extends StatefulWidget {
  const ProjectionScreen({super.key});

  @override
  State<ProjectionScreen> createState() => _ProjectionScreenState();
}

class _ProjectionScreenState extends State<ProjectionScreen> {
  static const engine = GraphEngine();
  ConceptGraph query = const ConceptGraph();
  ConceptGraph knowledge = const ConceptGraph();
  ProjectionResult? result;
  List<String> domainProblems = const [];
  var queryVersion = 0;
  var knowledgeVersion = 0;

  void _load({required bool target, required ConceptGraph graph}) {
    setState(() {
      if (target) {
        knowledge = graph;
        knowledgeVersion++;
      } else {
        query = graph;
        queryVersion++;
      }
      result = null;
      domainProblems = const [];
    });
  }

  void _loadTransformedPair() {
    setState(() {
      query = SharedGraphs.transformed;
      queryVersion++;
      knowledge = SharedGraphs.original;
      knowledgeVersion++;
      result = null;
      domainProblems = const [];
    });
  }

  void _run() {
    final problems = [
      ...AviationDomain.validate(query).map((p) => 'Recherche : $p'),
      ...AviationDomain.validate(knowledge).map((p) => 'Connaissances : $p'),
    ];
    setState(() {
      if (problems.isNotEmpty) {
        domainProblems = problems;
        result = null;
      } else {
        domainProblems = const [];
        result = engine.project(query, knowledge);
      }
    });
  }

  void _reset() {
    if (result != null || domainProblems.isNotEmpty) {
      setState(() {
        result = null;
        domainProblems = const [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mapping = result?.nodeMapping ?? const <String, String>{};
    final arcMapping = result?.arcMapping ?? const <String, String>{};
    final mine = SharedGraphs.representation;
    final hasMine = mine.nodes.isNotEmpty;
    final hasTransformed = SharedGraphs.transformed.nodes.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          title: 'Projection des graphes',
          subtitle: 'Recherchez une structure en préservant les types, individus, relations et arguments.',
        ),
        const SizedBox(height: 22),
        const SoftInfo(
          child: Text(
            'La projection répond à une question : « mon graphe de recherche est-il contenu dans les connaissances ? ». '
            'Un concept recherché accepte le même type ou un sous-type ; un individu précisé doit rester identique ; '
            'le référent * accepte n’importe quel individu. Les deux graphes doivent respecter le domaine aérien.',
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: hasMine
                  ? () => _load(target: false, graph: mine)
                  : null,
              icon: const Icon(Icons.download),
              label: const Text('Mon graphe (Représentation) → recherche'),
            ),
            OutlinedButton.icon(
              onPressed: hasMine
                  ? () => _load(target: true, graph: mine)
                  : null,
              icon: const Icon(Icons.download),
              label: const Text('Mon graphe (Représentation) → connaissances'),
            ),
            OutlinedButton.icon(
              onPressed: hasTransformed ? _loadTransformedPair : null,
              icon: const Icon(Icons.alt_route),
              label: const Text(
                'Graphe transformé → recherche, graphe d’origine → connaissances',
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Center(
          child: ElevatedButton.icon(
            onPressed: _run,
            icon: const Icon(Icons.join_inner),
            label: const Text('Vérifier la correspondance'),
          ),
        ),
        if (domainProblems.isNotEmpty) ...[
          const SizedBox(height: 18),
          StatusBanner(
            title: 'Graphe hors du domaine aérien : projection non lancée',
            message: domainProblems.join('\n'),
            success: false,
          ),
        ],
        if (result != null) ...[
          const SizedBox(height: 18),
          StatusBanner(
            title: result!.exists
                ? 'Une projection existe'
                : 'Aucune projection trouvée',
            message: result!.explanation,
            success: result!.exists,
          ),
        ],
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final left = _ProjectionPanel(
              eyebrow: 'GRAPHE DE RECHERCHE',
              title: 'Ce que je recherche',
              description:
                  'Construisez le motif à retrouver dans les connaissances.',
              version: queryVersion,
              graph: query,
              onChanged: (value) {
                query = value;
                _reset();
              },
              onExample: (value) => _load(target: false, graph: value),
              highlightedNodes: mapping.keys.toSet(),
              highlightedArcs: arcMapping.keys.toSet(),
            );
            final right = _ProjectionPanel(
              eyebrow: 'GRAPHE DE CONNAISSANCES',
              title: 'Les connaissances disponibles',
              description:
                  'Construisez le graphe dans lequel effectuer la recherche.',
              version: knowledgeVersion,
              graph: knowledge,
              onChanged: (value) {
                knowledge = value;
                _reset();
              },
              onExample: (value) => _load(target: true, graph: value),
              highlightedNodes: mapping.values.toSet(),
              highlightedArcs: arcMapping.values.toSet(),
            );
            if (constraints.maxWidth < 1000) {
              return Column(
                children: [left, const SizedBox(height: 28), right],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: left),
                const SizedBox(width: 18),
                Expanded(child: right),
              ],
            );
          },
        ),
        if (result?.exists ?? false) ...[
          const SizedBox(height: 20),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Correspondances trouvées',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                for (final entry in mapping.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '${query.node(entry.key).label} → ${knowledge.node(entry.value).label}',
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ProjectionPanel extends StatelessWidget {
  const _ProjectionPanel({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.version,
    required this.graph,
    required this.onChanged,
    required this.onExample,
    required this.highlightedNodes,
    required this.highlightedArcs,
  });
  final String eyebrow;
  final String title;
  final String description;
  final int version;
  final ConceptGraph graph;
  final ValueChanged<ConceptGraph> onChanged;
  final ValueChanged<ConceptGraph> onExample;
  final Set<String> highlightedNodes;
  final Set<String> highlightedArcs;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow,
        style: const TextStyle(
          color: Color(0xFF8A98AA),
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
        ),
      ),
      const SizedBox(height: 8),
      Text(title, style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 6),
      Text(description),
      const SizedBox(height: 13),
      PopupMenuButton<String>(
        tooltip: 'Charger un exemple',
        onSelected: (value) => onExample(
          value == 'reservation'
              ? reservationGraph()
              : value == 'complete'
              ? reservationGraph(extended: true)
              : transportGraph(),
        ),
        itemBuilder: (context) => const [
          PopupMenuItem(
            value: 'reservation',
            child: Text('Passager réserve Billet'),
          ),
          PopupMenuItem(
            value: 'complete',
            child: Text('Réservation + compagnie'),
          ),
          PopupMenuItem(
            value: 'transport',
            child: Text('Passager transporté par Airbus A320'),
          ),
        ],
        child: const AbsorbPointer(
          child: TextField(
            decoration: InputDecoration(
              labelText: 'Charger un exemple (facultatif)',
              suffixIcon: Icon(Icons.expand_more),
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      GraphEditor(
        key: ValueKey(version),
        initialGraph: graph,
        onChanged: onChanged,
        title: title,
        highlightedNodes: highlightedNodes,
        highlightedArcs: highlightedArcs,
        compact: true,
      ),
    ],
  );
}