import 'package:flutter/material.dart';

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
  // Historique des transformations et pile d'annulation.
  ConceptGraph snapshot = transportGraph();
  final List<ConceptGraph> undoStack = [];
  final List<String> history = [];
  final referentController = TextEditingController();

  GraphNode get selected => graph.node(selectedId);

  void _say(String text, {bool ok = true}) {
    message = text;
    messageOk = ok;
    // Chaque transformation réussie est mémorisée pour pouvoir l'annuler.
    if (ok && !identical(snapshot, graph)) {
      undoStack.add(snapshot);
      history.add(text);
      snapshot = graph;
    }
  }

  void _undo() {
    if (undoStack.isEmpty) return;
    setState(() {
      graph = undoStack.removeLast();
      snapshot = graph;
      final undone = history.removeLast();
      message = 'Annulé : $undone';
      messageOk = true;
    });
  }

  void _loadMine() {
    final mine = SharedGraphs.representation;
    final concepts =
        mine.nodes.where((node) => node.kind == NodeKind.concept).toList();
    final issues = AviationDomain.validate(mine, requireConnected: true);
    setState(() {
      if (concepts.isNotEmpty && issues.isNotEmpty) {
        _say(
          'Votre graphe est incomplet, corrigez-le dans « Représentation » '
          '(bouton « Vérifier le domaine aérien ») : ${issues.first}',
          ok: false,
        );
        return;
      }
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
      snapshot = mine;
      undoStack.clear();
      history.clear();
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
    try {
      final next = engine.generalizeType(graph, selectedId, parent);
      setState(() {
        graph = next;
        _say('$previous a été généralisé en $parent.');
      });
    } on ArgumentError catch (e) {
      setState(() => _say(e.message.toString(), ok: false));
    }
  }

  void _generalizeReferent() => setState(() {
        graph = engine.generalizeReferent(graph, selectedId);
        _say('Le référent est maintenant générique (*).');
      });

  void _specializeReferent() {
    final name = referentController.text.trim();
    if (name.isEmpty || name == '*') {
      setState(
        () => _say('Écrivez le nom de l’individu (par exemple Rahma).',
            ok: false),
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
    try {
      final next = engine.specializeType(graph, selectedId, subtype);
      setState(() {
        graph = next;
        _say('$previous a été spécialisé en $subtype.');
      });
    } on ArgumentError catch (e) {
      setState(() => _say(e.message.toString(), ok: false));
    }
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

  // Jointure par restriction : fusionne aussi le même individu si les types sont liés.
  var restrictJoin = false;

  void _joinWith(ConceptGraph other, String name) => setState(() {
        final shared = graph.nodes.any(
          (node) =>
              node.kind == NodeKind.concept &&
              !node.isGeneric &&
              other.nodes.any(
                (candidate) =>
                    candidate.kind == NodeKind.concept &&
                    !candidate.isGeneric &&
                    ((candidate.type == node.type &&
                            candidate.referent == node.referent) ||
                        (restrictJoin &&
                            !node.isGeneric &&
                            candidate.referent == node.referent &&
                            (hierarchy.isSameOrSubtype(
                                    node.type, candidate.type) ||
                                hierarchy.isSameOrSubtype(
                                    candidate.type, node.type)))),
              ),
        );
        if (!shared) {
          _say(
            'Jointure impossible avec $name : aucun concept identique (même type et même référent) dans les deux graphes.',
            ok: false,
          );
          return;
        }
        graph = engine.join(
          graph,
          other,
          restrict: restrictJoin,
        );
        selectedId =
            graph.nodes.firstWhere((node) => node.kind == NodeKind.concept).id;
        _say(
          restrictJoin
              ? 'Jointure par restriction effectuée avec $name : les concepts du même individu sont fusionnés avec le type le plus précis.'
              : 'Jointure effectuée avec $name, sur les concepts de même type et même référent.',
        );
      });

  void _join() => _joinWith(_landingGraph(), '« Atterrit à ALG »');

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
        ...graph.arcs.where((arc) => arc.from == relation.id).map(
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

    final concepts =
        graph.nodes.where((node) => node.kind == NodeKind.concept).toList();
    if (!concepts.any((node) => node.id == selectedId)) {
      selectedId = concepts.first.id;
    }
    final children = hierarchy.children(selected.type);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          title: 'Généralisation et spécialisation',
          subtitle:
              'Transformez réellement les types, référents et structures de vos graphes.',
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
            final controls =
                SectionCard(child: _controls(context, concepts, children));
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
                  const SizedBox(height: 14),
                  _projectionLink(),
                  const SizedBox(height: 12),
                  _logicBox(),
                  if (history.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _historyBox(),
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
        if (mode != 2) ...[
          const SizedBox(height: 20),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hiérarchie des types',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Le type du concept sélectionné est en bleu foncé. '
                  'Ses parents (généralisations) sont en bleu clair, '
                  'ses enfants (spécialisations) en cyan.',
                ),
                const SizedBox(height: 14),
                _TypeTree(hierarchy: hierarchy, selectedType: selected.type),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _projectionLink() {
    final forward = engine.project(graph, original).exists;
    final backward = engine.project(original, graph).exists;
    final verdict = forward && backward
        ? 'Les deux graphes sont équivalents : aucune précision perdue ni gagnée.'
        : forward
            ? 'Le graphe transformé est plus général : il se projette dans l’original, mais pas l’inverse.'
            : backward
                ? 'Le graphe transformé est plus précis : l’original se projette dans le transformé, mais pas l’inverse.'
                : 'Les deux graphes ne sont pas comparables par projection.';
    String mark(bool ok) => ok ? '✔' : '✘';
    return SoftInfo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lien avec la projection',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text('${mark(forward)} Graphe transformé → graphe d’origine'),
          Text('${mark(backward)} Graphe d’origine → graphe transformé'),
          const SizedBox(height: 6),
          Text(verdict),
        ],
      ),
    );
  }

  /// Formule logique du graphe courant et validité vis-à-vis du domaine :
  /// on voit comment chaque transformation change la formule.
  Widget _logicBox() {
    final problems = AviationDomain.validate(graph);
    String formula;
    String? formulaProblem;
    try {
      formula = LogicEngine().translate(graph).formula;
    } on ArgumentError catch (error) {
      formula = 'Formule indisponible';
      formulaProblem = error.message.toString();
    }
    return SoftInfo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Formule logique du graphe courant',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(formula, style: const TextStyle(fontSize: 12.5, height: 1.5)),
          if (formulaProblem != null) ...[
            const SizedBox(height: 6),
            Text(
              formulaProblem,
              style: const TextStyle(
                color: AirColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            problems.isEmpty
                ? 'Graphe valide pour le domaine du transport aérien.'
                : 'Attention : ${problems.join(' ')}',
            style: TextStyle(
              color: problems.isEmpty ? AirColors.success : AirColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _historyBox() {
    return SoftInfo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Historique des transformations',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < history.length; i++)
            Text('${i + 1}. ${history[i]}'),
        ],
      ),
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
            onPressed: hierarchy.parentByType[selected.type] == null
                ? null
                : _generalizeType,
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
            onPressed: selected.type != 'Avion' &&
                    hierarchy.isSameOrSubtype(selected.type, 'Avion')
                ? () => setState(() {
                      final previous = selected.type;
                      graph = engine.generalizeType(graph, selectedId, 'Avion');
                      _say('$previous a été généralisé directement en Avion.');
                    })
                : null,
            child: const Text('Remonter directement au type Avion'),
          ),
        ] else ...[
          ElevatedButton.icon(
            onPressed: _join,
            icon: const Icon(Icons.merge),
            label: const Text('Joindre avec « Atterrit à ALG »'),
          ),
          const SizedBox(height: 9),
          OutlinedButton.icon(
            onPressed: SharedGraphs.representation.nodes.isEmpty
                ? null
                : () => _joinWith(
                      SharedGraphs.representation,
                      'votre graphe de Représentation',
                    ),
            icon: const Icon(Icons.merge_type),
            label: const Text('Joindre avec mon graphe (Représentation)'),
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
              'Deux concepts sont joints seulement si leur type et leur référent sont identiques. '
              'Pour joindre votre propre graphe, construisez-le d’abord dans « Représentation ».',
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: restrictJoin,
            onChanged: (value) => setState(() => restrictJoin = value),
            title: const Text('Jointure par restriction'),
            subtitle: const Text(
              'Fusionne aussi [Avion : F-AGRA] et [Airbus A320 : F-AGRA] en gardant le type le plus précis.',
            ),
          ),
        ],
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: undoStack.isEmpty ? null : _undo,
          icon: const Icon(Icons.undo),
          label: const Text('Annuler la dernière transformation'),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => setState(() {
            graph = transportGraph();
            original = transportGraph();
            snapshot = graph;
            undoStack.clear();
            history.clear();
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

/// Arbre de la hiérarchie des types, avec le type sélectionné, ses parents
/// et ses enfants mis en évidence.
class _TypeTree extends StatelessWidget {
  const _TypeTree({required this.hierarchy, required this.selectedType});

  final TypeHierarchy hierarchy;
  final String selectedType;

  Set<String> _descendants(String type) {
    final result = <String>{};
    void visit(String current) {
      for (final child in hierarchy.children(current)) {
        if (result.add(child)) visit(child);
      }
    }

    visit(type);
    return result;
  }

  Widget _node(String type, int depth) {
    final isSelected = type == selectedType;
    final isAncestor = hierarchy.ancestors(selectedType).contains(type);
    final isDescendant = _descendants(selectedType).contains(type);
    final background = isSelected
        ? AirColors.blue
        : isAncestor
            ? AirColors.sky
            : isDescendant
                ? const Color(0xFFD7F6FA)
                : Colors.white;
    final border = isSelected
        ? AirColors.blue
        : isAncestor
            ? AirColors.blue
            : isDescendant
                ? AirColors.cyan
                : AirColors.border;
    return Padding(
      padding: EdgeInsets.only(left: depth * 26.0, bottom: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (depth > 0)
            const Padding(
              padding: EdgeInsets.only(right: 6),
              child: Icon(
                Icons.subdirectory_arrow_right,
                size: 18,
                color: AirColors.muted,
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: background,
              border: Border.all(color: border, width: 1.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              type,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? Colors.white : AirColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final known = {
      ...hierarchy.parentByType.keys,
      ...hierarchy.parentByType.values,
    };
    final roots = hierarchy.parentByType.values
        .toSet()
        .difference(hierarchy.parentByType.keys.toSet())
        .toList()
      ..sort();
    final rows = <Widget>[];
    void add(String type, int depth) {
      rows.add(_node(type, depth));
      final kids = hierarchy.children(type)..sort();
      for (final kid in kids) {
        add(kid, depth + 1);
      }
    }

    for (final root in roots) {
      add(root, 0);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!known.contains(selectedType))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '« $selectedType » n’a ni supertype ni sous-type dans la hiérarchie : '
              'on ne peut ni le généraliser ni le spécialiser en changeant son type.',
            ),
          ),
        ...rows,
      ],
    );
  }
}
