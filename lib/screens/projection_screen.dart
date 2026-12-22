import 'package:flutter/material.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

import '../domain.dart';
import '../knowledge_store.dart';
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
  ConceptGraph query = SharedGraphs.projectionQuery;
  ConceptGraph knowledge = SharedGraphs.projectionKnowledge;
  ProjectionResult? result;
  List<String> domainProblems = const [];
  ConceptGraph fact = SharedGraphs.projectionFact;
  var factVersion = 0;
  String? learnMessage;
  var learnOk = true;
  var loading = false;
  var showTrace = false;
  var solutionIndex = 0;
  var queryVersion = 0;
  var knowledgeVersion = 0;
  // Vrai quand la base partagée est chargée : on peut alors la mettre à jour.
  var synced = false;

  @override
  void initState() {
    super.initState();
    KnowledgeStore.ensureLoaded().then((_) {
      if (!mounted) return;
      setState(() {
        synced = true;
        if (SharedKnowledge.graph.nodes.isNotEmpty && knowledge.nodes.isEmpty) {
          knowledge = SharedKnowledge.graph;
          SharedGraphs.projectionKnowledge = knowledge;
          knowledgeVersion++;
        }
      });
    });
  }

  void _load({required bool target, required ConceptGraph graph}) {
    setState(() {
      if (target) {
        knowledge = graph;
        SharedGraphs.projectionKnowledge = graph;
        knowledgeVersion++;
      } else {
        query = graph;
        SharedGraphs.projectionQuery = graph;
        queryVersion++;
      }
      result = null;
      domainProblems = const [];
    });
  }

  void _loadTransformedPair() {
    setState(() {
      query = SharedGraphs.transformed;
      SharedGraphs.projectionQuery = query;
      queryVersion++;
      knowledge = SharedGraphs.original;
      SharedGraphs.projectionKnowledge = knowledge;
      knowledgeVersion++;
      result = null;
      domainProblems = const [];
    });
  }

  /// La base apprend un fait : on le joint aux connaissances (jointure sur
  /// les concepts identiques, puis suppression des doublons).
  void _learn() {
    final problems = AviationDomain.validate(fact, requireConnected: true);
    if (problems.isNotEmpty) {
      setState(() {
        learnMessage = 'Fait refusé : ${problems.join(' ')}';
        learnOk = false;
      });
      return;
    }
    final merged =
        knowledge.nodes.isEmpty ? fact : engine.join(knowledge, fact);
    final addedNodes = merged.nodes.length - knowledge.nodes.length;
    final addedArcs = merged.arcs.length - knowledge.arcs.length;
    setState(() {
      learnOk = true;
      if (addedNodes == 0 && addedArcs == 0) {
        learnMessage = 'Ce fait est déjà connu : la base n’a pas changé.';
        return;
      }
      knowledge = merged;
      SharedGraphs.projectionKnowledge = merged;
      SharedKnowledge.graph = merged;
      KnowledgeStore.save();
      knowledgeVersion++;
      result = null;
      domainProblems = const [];
      learnMessage =
          'Fait appris : $addedNodes élément(s) et $addedArcs arc(s) ajoutés à la base. Relancez la vérification pour voir la réponse changer.';
    });
  }

  Future<void> _run() async {
    final problems = [
      ...AviationDomain.validate(query).map((p) => 'Recherche : $p'),
      ...AviationDomain.validate(knowledge).map((p) => 'Connaissances : $p'),
    ];
    if (problems.isNotEmpty) {
      setState(() {
        domainProblems = problems;
        result = null;
      });
      return;
    }
    final searched = query;
    final target = knowledge;
    setState(() {
      loading = true;
      domainProblems = const [];
      result = null;
      solutionIndex = 0;
    });
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() {
      loading = false;
      // Si un graphe a été modifié pendant la recherche, on abandonne.
      if (identical(searched, query) && identical(target, knowledge)) {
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

  Widget _solutionPicker(int count, int shown) {
    return SoftInfo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            count >= GraphEngine.maxSolutions
                ? 'Il y a ${GraphEngine.maxSolutions} projections ou plus. Choisissez celle à afficher :'
                : 'Il y a $count projections possibles. Choisissez celle à afficher :',
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < count; i++)
                ChoiceChip(
                  label: Text('Projection ${i + 1}'),
                  selected: shown == i,
                  onSelected: (_) => setState(() => solutionIndex = i),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _traceCard(BuildContext context) {
    final trace = result!.trace;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => showTrace = !showTrace),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Étapes de la recherche (retour arrière) · ${trace.length} lignes',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Icon(showTrace ? Icons.expand_less : Icons.expand_more),
              ],
            ),
          ),
          if (showTrace) ...[
            const SizedBox(height: 12),
            for (final line in trace)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  line,
                  style: const TextStyle(fontSize: 12.5, height: 1.5),
                ),
              ),
          ],
        ],
      ),
    );
  }

  String _formula(ConceptGraph graph) {
    try {
      return const LogicEngine().translate(graph).formula;
    } on ArgumentError catch (error) {
      return 'Formule indisponible : ${error.message}';
    }
  }

  /// Théorème du cours : Q se projette dans K ⇔ formule(Q) se déduit de
  /// formule(K) et des règles de hiérarchie. On fait les deux calculs.
  Widget _entailCard(BuildContext context) {
    EntailmentResult? proof;
    String? problem;
    try {
      proof = const LogicEngine().entails(
        knowledge,
        query,
        TypeHierarchy.aviation,
      );
    } on ArgumentError catch (error) {
      problem = error.message.toString();
    }
    final projects = result!.exists;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Vérification par déduction logique',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Q se projette dans K si et seulement si la formule de Q se déduit de la formule de K et des règles de hiérarchie. Les deux calculs sont faits séparément.',
          ),
          const SizedBox(height: 12),
          if (proof == null)
            Text('Déduction impossible : $problem')
          else ...[
            Text(
              'Projection : ${projects ? 'oui' : 'non'}   ·   Déduction : ${proof.entailed ? 'oui' : 'non'}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              proof.entailed == projects
                  ? '✔ Les deux méthodes concordent.'
                  : '⚠ Les deux méthodes divergent : notez ce cas, il est à étudier.',
            ),
            const SizedBox(height: 10),
            for (final line in proof.steps)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  line,
                  style: const TextStyle(fontSize: 12.5, height: 1.5),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _logicCard(BuildContext context) {
    final exists = result!.exists;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lien avec la logique',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          const Text('Connaissances (K)'),
          const SizedBox(height: 4),
          Text(
            _formula(knowledge),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          const Text('Recherche (Q)'),
          const SizedBox(height: 4),
          Text(
            _formula(query),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          SoftInfo(
            child: Text(
              exists
                  ? 'Une projection existe : Q se déduit de K, avec les règles de hiérarchie des types (K ∧ hiérarchie ⊨ Q). '
                      'Chaque * de Q est un ∃ qui trouve son témoin dans K.'
                  : 'Aucune projection : on ne peut pas prouver Q à partir de K par projection.',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportGraph(bool target) async {
    final graph = target ? knowledge : query;
    final controller = TextEditingController(text: graph.encode());
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(target
            ? 'Exporter les connaissances JSON'
            : 'Exporter la recherche JSON'),
        content: SizedBox(
          width: 520,
          child: TextField(
            controller: controller,
            readOnly: true,
            maxLines: 12,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _importGraph(bool target) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(target
            ? 'Importer les connaissances JSON'
            : 'Importer la recherche JSON'),
        content: SizedBox(
          width: 520,
          child: TextField(
            controller: controller,
            maxLines: 12,
            decoration:
                const InputDecoration(hintText: 'Collez ici le JSON du graphe'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              try {
                final graph = ConceptGraph.decode(controller.text);
                Navigator.pop(context);
                _load(target: target, graph: graph);
              } on FormatException {
                setState(() {
                  domainProblems = const [
                    'JSON invalide : impossible d’importer ce graphe.'
                  ];
                });
              } catch (_) {
                setState(() {
                  domainProblems = const [
                    'Le contenu JSON ne correspond pas à un graphe.'
                  ];
                });
              }
            },
            child: const Text('Importer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // La base de connaissances est partagée avec l'écran « Raisonnement ».
    if (synced) SharedKnowledge.graph = knowledge;
    final solutions = result?.solutions ?? const <ProjectionSolution>[];
    final shown = solutionIndex < solutions.length ? solutionIndex : 0;
    final mapping = solutions.isEmpty
        ? const <String, String>{}
        : solutions[shown].nodeMapping;
    final arcMapping = solutions.isEmpty
        ? const <String, String>{}
        : solutions[shown].arcMapping;
    final mine = SharedGraphs.representation;
    final hasMine = mine.nodes.isNotEmpty;
    final hasTransformed = SharedGraphs.transformed.nodes.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          title: 'Projection des graphes',
          subtitle:
              'Recherchez une structure en préservant les types, individus, relations et arguments.',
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
              onPressed:
                  hasMine ? () => _load(target: false, graph: mine) : null,
              icon: const Icon(Icons.download),
              label: const Text('Mon graphe (Représentation) → recherche'),
            ),
            OutlinedButton.icon(
              onPressed:
                  hasMine ? () => _load(target: true, graph: mine) : null,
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
            OutlinedButton.icon(
              onPressed: () => _exportGraph(false),
              icon: const Icon(Icons.upload_file),
              label: const Text('Exporter la recherche JSON'),
            ),
            OutlinedButton.icon(
              onPressed: () => _importGraph(false),
              icon: const Icon(Icons.download),
              label: const Text('Importer la recherche JSON'),
            ),
            OutlinedButton.icon(
              onPressed: () => _exportGraph(true),
              icon: const Icon(Icons.upload_file),
              label: const Text('Exporter les connaissances JSON'),
            ),
            OutlinedButton.icon(
              onPressed: () => _importGraph(true),
              icon: const Icon(Icons.download),
              label: const Text('Importer les connaissances JSON'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Center(
          child: ElevatedButton.icon(
            onPressed: loading ? null : _run,
            icon: const Icon(Icons.join_inner),
            label: const Text('Vérifier la correspondance'),
          ),
        ),
        if (loading) ...[
          const SizedBox(height: 18),
          const SoftInfo(
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Expanded(child: Text('Recherche d’une projection en cours…')),
              ],
            ),
          ),
        ],
        if (domainProblems.isNotEmpty) ...[
          const SizedBox(height: 18),
          StatusBanner(
            title: 'Graphe incomplet ou incohérent : projection non lancée',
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
          if (solutions.length > 1) ...[
            const SizedBox(height: 14),
            _solutionPicker(solutions.length, shown),
          ],
          const SizedBox(height: 14),
          _traceCard(context),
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
                SharedGraphs.projectionQuery = value;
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
                SharedGraphs.projectionKnowledge = value;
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
        const SizedBox(height: 28),
        _ProjectionPanel(
          eyebrow: 'APPRENDRE UN FAIT',
          title: 'Enrichir les connaissances',
          description:
              'Construisez un fait, puis ajoutez-le aux connaissances : la base apprend. Relancez ensuite la vérification pour voir la réponse changer.',
          version: factVersion,
          graph: fact,
          onChanged: (value) {
            fact = value;
            SharedGraphs.projectionFact = value;
          },
          onExample: (value) => setState(() {
            fact = value;
            SharedGraphs.projectionFact = value;
            factVersion++;
          }),
          highlightedNodes: const {},
          highlightedArcs: const {},
        ),
        const SizedBox(height: 14),
        Center(
          child: ElevatedButton.icon(
            onPressed: _learn,
            icon: const Icon(Icons.library_add),
            label: const Text('Ajouter ce fait aux connaissances'),
          ),
        ),
        if (learnMessage != null) ...[
          const SizedBox(height: 14),
          StatusBanner(
            title: learnOk
                ? (learnMessage?.startsWith('Ce fait est déjà connu') == true
                    ? 'Aucune modification'
                    : 'Base de connaissances mise à jour')
                : 'Fait refusé',
            message: learnMessage!,
            success: learnOk,
          ),
        ],
        const SizedBox(height: 20),
        if (result != null) ...[
          const SizedBox(height: 20),
          _logicCard(context),
          const SizedBox(height: 20),
          _entailCard(context),
        ],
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

class _ProjectionPanel extends StatefulWidget {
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
  State<_ProjectionPanel> createState() => _ProjectionPanelState();
}

class _ProjectionPanelState extends State<_ProjectionPanel> {
  // Nom de l'exemple choisi, affiché dans la barre.
  String? chosen;

  static const names = {
    'reservation': 'Passager réserve Billet',
    'complete': 'Réservation + compagnie',
    'transport': 'Passager transporté par Airbus A320',
    'vide': 'Graphe vide (je construis le mien)',
  };

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.eyebrow,
            style: const TextStyle(
              color: Color(0xFF8A98AA),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(widget.title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text(widget.description),
          const SizedBox(height: 13),
          PopupMenuButton<String>(
            tooltip: 'Charger un exemple',
            onSelected: (value) {
              setState(() => chosen = names[value]);
              widget.onExample(
                value == 'vide'
                    ? const ConceptGraph()
                    : value == 'reservation'
                        ? reservationGraph()
                        : value == 'complete'
                            ? reservationGraph(extended: true)
                            : transportGraph(),
              );
            },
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
              PopupMenuItem(
                value: 'vide',
                child: Text('Graphe vide (je construis le mien)'),
              ),
            ],
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Charger un exemple (facultatif)',
                suffixIcon: Icon(Icons.expand_more),
              ),
              child: Text(chosen ?? 'Aucun exemple : graphe libre'),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Vous pouvez aussi écrire votre propre graphe avec l’éditeur ci-dessous : ajoutez des concepts et des relations, ou partez d’un graphe vide.',
            style: TextStyle(fontSize: 12, color: Color(0xFF8A98AA)),
          ),
          const SizedBox(height: 14),
          GraphEditor(
            key: ValueKey(widget.version),
            initialGraph: widget.graph,
            onChanged: widget.onChanged,
            title: widget.title,
            highlightedNodes: widget.highlightedNodes,
            highlightedArcs: widget.highlightedArcs,
            compact: true,
          ),
        ],
      );
}
