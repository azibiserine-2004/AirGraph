import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

import '../domain.dart';
import '../sample_data.dart';
import '../widgets/common.dart';
import '../widgets/graph_canvas.dart';

class TransformationsScreen extends StatefulWidget {
  const TransformationsScreen({super.key});

  @override
  State<TransformationsScreen> createState() => _TransformationsScreenState();
}

class _TransformationsScreenState extends State<TransformationsScreen> {
  static const engine = GraphEngine();
  static const hierarchy = TypeHierarchy.aviation;
  var mode = 0;
  late ConceptGraph graph = transportGraph();
  // Graphe de départ, conservé pour pouvoir tester la projection ensuite.
  ConceptGraph original = transportGraph();
  String selectedId = 'a320';
  String? message;
  bool messageOk = true;
  final referentController = TextEditingController();

  GraphNode get selected => graph.node(selectedId);

  void _say(String text, {bool ok = true}) {
    message = text;
    messageOk = ok;
  }

  void _loadMine() {
    final mine = SharedGraphs.representation;
    final concepts = mine.nodes
        .where((node) => node.kind == NodeKind.concept)
        .toList();
    setState(() {
      if (concepts.isEmpty) {
        _say(
          'Votre graphe de Représentation ne contient aucun concept. '
          'Construisez-le d’abord dans « Représentation ».',
          ok: false,
        );
        return;
      }
      graph = mine;
      original = mine;
      selectedId = concepts.first.id;
      _say('Votre graphe de Représentation est chargé.');
    });
  }

  void _generalizeType() {
    final previous = selected.type;
    final parent = hierarchy.parentByType[previous];
    if (parent == null) {
      setState(
        () => _say(
          '${selected.type} ne possède pas de supertype connu.',
          ok: false,
        ),
      );
      return;
    }
    setState(() {
      graph = engine.generalizeType(graph, selectedId, parent);
      _say('$previous a été généralisé en $parent.');
    });
  }

  void _generalizeReferent() => setState(() {
    graph = engine.generalizeReferent(graph, selectedId);
    _say('Le référent est maintenant générique (*).');
  });

  void _specializeReferent() {
    final name = referentController.text.trim();
    if (name.isEmpty || name == '*') {
      setState(
        () => _say('Écrivez le nom de l’individu (par exemple Rahma).', ok: false),
      );
      return;
    }
    setState(() {
      final type = selected.type;
      graph = graph.copyWith(
        nodes: graph.nodes
            .map(
              (node) => node.id == selectedId
                  ? node.copyWith(
                      referent: name,
                      label: node.label == node.type ? name : node.label,
                    )
                  : node,
            )
            .toList(),
      );
      _say('$type : * a été spécialisé en $type : $name.');
    });
  }

  void _specialize(String subtype) {
    final previous = selected.type;
    setState(() {
      graph = engine.specializeType(graph, selectedId, subtype);
      _say('$previous a été spécialisé en $subtype.');
    });
  }

  ConceptGraph _landingGraph() => const ConceptGraph(
    nodes: [
      GraphNode(
        id: 'shared-aircraft',
        label: 'F-AGRA',
        kind: NodeKind.concept,
        type: 'Airbus A320',
        referent: 'F-AGRA',
        position: GraphPoint(100, 300),
      ),
      GraphNode(
        id: 'airport',
        label: 'ALG',
        kind: NodeKind.concept,
        type: 'Aéroport',
        referent: 'ALG',
        position: GraphPoint(510, 300),
      ),
      GraphNode(
        id: 'lands',
        label: 'Atterrit à',
        kind: NodeKind.relation,
        position: GraphPoint(305, 350),
      ),
    ],
    arcs: [
      GraphArc(
        id: 'lands-1',
        from: 'lands',
        to: 'shared-aircraft',
        argument: 1,
      ),
      GraphArc(id: 'lands-2', from: 'lands', to: 'airport', argument: 2),
    ],
  );

  void _join() => setState(() {
    final shared = graph.nodes.any(
      (node) => node.type == 'Airbus A320' && node.referent == 'F-AGRA',
    );
    if (!shared) {
      _say(
        'Jointure impossible : aucun concept [Airbus A320 : F-AGRA]. Réinitialisez l’exemple.',
        ok: false,
      );
      return;
    }
    graph = engine.join(graph, _landingGraph());
    selectedId = graph.nodes
        .firstWhere((node) => node.kind == NodeKind.concept)
        .id;
    _say('Jointure effectuée sur les concepts de même type et même référent.');
  });

  void _addDuplicateAndSimplify() {
    final relations = graph.nodes.where((n) => n.kind == NodeKind.relation);
    final relation = relations.isEmpty ? null : relations.first;
    if (relation == null) {
      setState(() => _say('Ajoutez d’abord une relation.', ok: false));
      return;
    }
    final duplicateId = '${relation.id}-double';
    final withDuplicate = graph.copyWith(
      nodes: [
        ...graph.nodes,
        GraphNode(
          id: duplicateId,
          label: relation.label,
          kind: NodeKind.relation,
          position: relation.position + const GraphPoint(0, 60),
        ),
      ],
      arcs: [
        ...graph.arcs,
        ...graph.arcs
            .where((arc) => arc.from == relation.id)
            .map(
              (arc) => GraphArc(
                id: '${arc.id}-double',
                from: duplicateId,
                to: arc.to,
                argument: arc.argument,
              ),
            ),
      ],
    );
    setState(() {
      graph = engine.simplifyDuplicates(withDuplicate);
      _say('La relation en double a été détectée et supprimée.');
    });
  }

  @override
  Widget build(BuildContext context) {
    // Mémorise les graphes pour l'écran « Projection ».
    SharedGraphs.original = original;
    SharedGraphs.transformed = graph;

    final concepts = graph.nodes
        .where((node) => node.kind == NodeKind.concept)
        .toList();
    if (!concepts.any((node) => node.id == selectedId)) {
      selectedId = concepts.first.id;
    }
    final children = hierarchy.children(selected.type);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          title: 'Généralisation et spécialisation',
          subtitle: 'Transformez réellement les types, référents et structures de vos graphes.',
        ),
        const SizedBox(height: 22),
        const SoftInfo(
          child: Text(
            'Généraliser = perdre de la précision (Airbus A320 → Avion). '
            'Spécialiser = en gagner (Avion → Avion privé). '
            'Après une transformation, allez dans « Projection » et cliquez sur '
            '« Graphe transformé → recherche, graphe d’origine → connaissances » : '
            'un graphe généralisé se projette dans l’original, pas un graphe spécialisé.',
          ),
        ),
        const SizedBox(height: 18),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 0,
                icon: Icon(Icons.arrow_upward),
                label: Text('Généralisation'),
              ),
              ButtonSegment(
                value: 1,
                icon: Icon(Icons.call_split),
                label: Text('Spécialisation'),
              ),
              ButtonSegment(
                value: 2,
                icon: Icon(Icons.merge),
                label: Text('Jointure et simplification'),
              ),
            ],
            selected: {mode},
            onSelectionChanged: (value) => setState(() {
              mode = value.first;
              message = null;
            }),
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final controls = SectionCard(child: _controls(context, concepts, children));
            final canvas = SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Résultat de la transformation',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 14),
                  GraphCanvas(
                    graph: graph,
                    highlightedNodes: {selectedId},
                    height: 420,
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 14),
                    StatusBanner(
                      title: messageOk
                          ? 'Transformation appliquée'
                          : 'Opération refusée',
                      message: message!,
                      success: messageOk,
                    ),
                  ],
                ],
              ),
            );
            if (constraints.maxWidth < 900) {
              return Column(
                children: [controls, const SizedBox(height: 18), canvas],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 320, child: controls),
                const SizedBox(width: 20),
                Expanded(child: canvas),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _controls(
    BuildContext context,
    List<GraphNode> concepts,
    List<String> children,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          mode == 0
              ? 'Du particulier au général'
              : mode == 1
              ? 'Du général au particulier'
              : 'Combiner et nettoyer',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        Text(
          mode == 0
              ? 'Remplacez un type par son parent ou un individu par *.'
              : mode == 1
              ? 'Remplacez * par un individu, ou restreignez le type vers l’un de ses sous-types.'
              : 'Joignez des graphes sur leurs concepts identiques et simplifiez les doublons.',
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: _loadMine,
          icon: const Icon(Icons.download),
          label: const Text('Charger mon graphe (Représentation)'),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: selectedId,
          decoration: const InputDecoration(labelText: 'Concept sélectionné'),
          items: concepts
              .map(
                (node) => DropdownMenuItem(
                  value: node.id,
                  child: Text('${node.label} · ${node.type}'),
                ),
              )
              .toList(),
          onChanged: (value) => setState(() {
            selectedId = value ?? selectedId;
            message = null;
          }),
        ),
        const SizedBox(height: 16),
        if (mode == 0) ...[
          ElevatedButton(
            onPressed: _generalizeType,
            child: Text(
              hierarchy.parentByType[selected.type] == null
                  ? 'Aucun supertype connu'
                  : 'Vers ${hierarchy.parentByType[selected.type]}',
            ),
          ),
          const SizedBox(height: 9),
          OutlinedButton(
            onPressed: selected.isGeneric ? null : _generalizeReferent,
            child: const Text('Individu → référent *'),
          ),
          const SizedBox(height: 16),
          SoftInfo(
            child: Text(
              [
                selected.type,
                ...hierarchy.ancestors(selected.type),
              ].join(' → '),
            ),
          ),
        ] else if (mode == 1) ...[
          if (selected.isGeneric) ...[
            TextField(
              controller: referentController,
              decoration: const InputDecoration(
                labelText: 'Nom de l’individu (ex. Rahma)',
              ),
            ),
            const SizedBox(height: 9),
            ElevatedButton(
              onPressed: _specializeReferent,
              child: const Text('Référent * → individu'),
            ),
            const SizedBox(height: 16),
          ],
          if (children.isEmpty)
            const SoftInfo(
              child: Text('Aucun sous-type direct connu pour ce concept.'),
            ),
          for (final child in children) ...[
            ElevatedButton(
              onPressed: () => _specialize(child),
              child: Text('Spécialiser en $child'),
            ),
            const SizedBox(height: 9),
          ],
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => setState(() {
              graph = ConceptGraph(
                nodes: graph.nodes
                    .map(
                      (node) => node.id == selectedId
                          ? node.copyWith(type: 'Avion')
                          : node,
                    )
                    .toList(),
                arcs: graph.arcs,
              );
              _say('Le concept sélectionné est maintenant de type Avion.');
            }),
            child: const Text('Charger le type Avion'),
          ),
        ] else ...[
          ElevatedButton.icon(
            onPressed: _join,
            icon: const Icon(Icons.merge),
            label: const Text('Joindre avec « Atterrit à ALG »'),
          ),
          const SizedBox(height: 9),
          OutlinedButton.icon(
            onPressed: _addDuplicateAndSimplify,
            icon: const Icon(Icons.auto_fix_high),
            label: const Text('Tester et simplifier un doublon'),
          ),
          const SizedBox(height: 16),
          const SoftInfo(
            child: Text(
              'Deux concepts sont joints seulement si leur type et leur référent sont identiques.',
            ),
          ),
        ],
        const SizedBox(height: 18),
        TextButton.icon(
          onPressed: () => setState(() {
            graph = transportGraph();
            original = transportGraph();
            selectedId = 'a320';
            message = null;
          }),
          icon: const Icon(Icons.restart_alt),
          label: const Text('Réinitialiser l’exemple'),
        ),
      ],
    );
  }
}