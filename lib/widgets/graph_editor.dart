import 'package:flutter/material.dart';

import '../app_theme.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

import '../domain.dart';
import 'common.dart';
import 'graph_canvas.dart';

class GraphEditor extends StatefulWidget {
  const GraphEditor({
    required this.initialGraph,
    required this.onChanged,
    this.title = 'Graphe conceptuel',
    this.highlightedNodes = const {},
    this.highlightedArcs = const {},
    this.compact = false,
    super.key,
  });

  final ConceptGraph initialGraph;
  final ValueChanged<ConceptGraph> onChanged;
  final String title;
  final Set<String> highlightedNodes;
  final Set<String> highlightedArcs;
  final bool compact;

  @override
  State<GraphEditor> createState() => _GraphEditorState();
}

class _GraphEditorState extends State<GraphEditor> {
  static const _engine = GraphEngine();
  late ConceptGraph _graph;
  final _undo = <ConceptGraph>[];
  final _redo = <ConceptGraph>[];
  bool _dragging = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _graph = widget.initialGraph;
  }

  void _commit(ConceptGraph next) {
    _undo.add(_graph);
    _redo.clear();
    _set(next);
  }

  void _set(ConceptGraph next) {
    setState(() {
      _graph = next;
      _message = null;
    });
    widget.onChanged(next);
  }

  void _history(bool backward) {
    final source = backward ? _undo : _redo;
    if (source.isEmpty) return;
    final destination = backward ? _redo : _undo;
    destination.add(_graph);
    _set(source.removeLast());
  }

  String _id(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}';

  GraphPoint _freePosition() {
    for (var row = 0; row < 4; row++) {
      for (var column = 0; column < 3; column++) {
        final candidate = GraphPoint(
          110.0 + column * 185,
          85.0 + row * 120,
        );
        final occupied = _graph.nodes.any(
          (node) =>
              (node.position.dx - candidate.dx).abs() < 150 &&
              (node.position.dy - candidate.dy).abs() < 90,
        );
        if (!occupied) return candidate;
      }
    }
    return GraphPoint(
      110.0 + (_graph.nodes.length % 3) * 185,
      450.0,
    );
  }

  Future<void> _showNodeDialog({GraphNode? node}) async {
    var kind = node?.kind ?? NodeKind.concept;

    // Choix proposés : ceux du domaine aérien (plus la valeur actuelle si on
    // modifie un ancien élément qui n'en fait pas partie).
    final currentType =
        (node != null && node.kind == NodeKind.concept) ? node.type : '';
    final typeChoices = [
      ...AviationDomain.conceptTypes,
      if (currentType.isNotEmpty &&
          !AviationDomain.conceptTypes.contains(currentType))
        currentType,
    ];
    var type = currentType.isNotEmpty ? currentType : typeChoices.first;

    final currentRelation =
        (node != null && node.kind == NodeKind.relation) ? node.label : '';
    final relationChoices = [
      ...AviationDomain.relationNames,
      if (currentRelation.isNotEmpty &&
          !AviationDomain.relationNames.contains(currentRelation))
        currentRelation,
    ];
    var relationName =
        currentRelation.isNotEmpty ? currentRelation : relationChoices.first;

    final referent = TextEditingController(
      text: (node != null && node.kind == NodeKind.concept)
          ? (node.referent ?? '*')
          : '*',
    );

    final result = await showDialog<GraphNode>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            node == null ? 'Ajouter un élément' : 'Modifier l’élément',
          ),
          content: SizedBox(
            width: 430,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<NodeKind>(
                    segments: const [
                      ButtonSegment(
                        value: NodeKind.concept,
                        label: Text('Concept'),
                        icon: Icon(Icons.crop_16_9),
                      ),
                      ButtonSegment(
                        value: NodeKind.relation,
                        label: Text('Relation'),
                        icon: Icon(Icons.circle_outlined),
                      ),
                    ],
                    selected: {kind},
                    onSelectionChanged: node == null
                        ? (value) => setDialogState(() => kind = value.first)
                        : null,
                  ),
                  const SizedBox(height: 18),
                  if (kind == NodeKind.concept) ...[
                    DropdownButtonFormField<String>(
                      initialValue: type,
                      decoration: const InputDecoration(
                        labelText: 'Type (domaine aérien)',
                      ),
                      items: typeChoices
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => type = value ?? type),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: referent,
                      decoration: const InputDecoration(
                        labelText: 'Référent',
                        helperText:
                            '* = un quelconque. Sinon un nom : Alice, AH1001, F-AGRA, ALG…',
                        helperMaxLines: 2,
                      ),
                    ),
                  ] else ...[
                    DropdownButtonFormField<String>(
                      initialValue: relationName,
                      decoration: const InputDecoration(
                        labelText: 'Relation (domaine aérien)',
                      ),
                      items: relationChoices
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setDialogState(
                        () => relationName = value ?? relationName,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Signature : ${AviationDomain.describe(relationName)}',
                        style: const TextStyle(
                          color: AirColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () {
                final ref =
                    referent.text.trim().isEmpty ? '*' : referent.text.trim();
                Navigator.pop(
                  context,
                  GraphNode(
                    id: node?.id ?? _id('node'),
                    label: kind == NodeKind.relation
                        ? relationName
                        : (ref == '*' ? type : ref),
                    kind: kind,
                    type: kind == NodeKind.concept ? type : '',
                    referent: kind == NodeKind.concept ? ref : null,
                    position: node?.position ?? _freePosition(),
                  ),
                );
              },
              child: Text(node == null ? 'Ajouter' : 'Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    _commit(
      _graph.copyWith(
        nodes: node == null
            ? [..._graph.nodes, result]
            : _graph.nodes
                .map((item) => item.id == node.id ? result : item)
                .toList(),
      ),
    );
  }

  int _firstFreeArgument(String relationId) {
    final used = _graph.arcs
        .where((arc) => arc.from == relationId)
        .map((arc) => arc.argument)
        .toSet();
    var number = 1;
    while (used.contains(number)) {
      number++;
    }
    return number;
  }

  Future<void> _showArcDialog({GraphArc? existing}) async {
    final relations =
        _graph.nodes.where((node) => node.kind == NodeKind.relation).toList();
    final concepts =
        _graph.nodes.where((node) => node.kind == NodeKind.concept).toList();
    if (relations.isEmpty || concepts.isEmpty) {
      setState(() {
        _message =
            'Ajoutez au moins une relation et un concept avant de créer un arc.';
      });
      return;
    }
    var from = existing?.from ?? relations.first.id;
    var to = existing?.to ?? concepts.first.id;
    var argument = existing?.argument ?? _firstFreeArgument(from);
    final result = await showDialog<GraphArc>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final relationLabel = _graph.node(from).label;
          final arity = AviationDomain.arityOf(relationLabel) ?? 2;
          if (argument > arity) argument = arity;
          if (argument < 1) argument = 1;
          return AlertDialog(
            title: Text(existing == null ? 'Ajouter un arc' : 'Modifier l’arc'),
            content: SizedBox(
              width: 430,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: from,
                    decoration: const InputDecoration(
                      labelText: 'Relation source',
                    ),
                    items: relations
                        .map(
                          (node) => DropdownMenuItem(
                            value: node.id,
                            child: Text(node.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setDialogState(() {
                      from = value ?? from;
                      argument = _firstFreeArgument(from);
                    }),
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Signature : ${AviationDomain.describe(relationLabel)}',
                      style: const TextStyle(
                        color: AirColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: to,
                    decoration: const InputDecoration(
                      labelText: 'Concept argument',
                    ),
                    items: concepts
                        .map(
                          (node) => DropdownMenuItem(
                            value: node.id,
                            child: Text('${node.label} (${node.type})'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setDialogState(() => to = value ?? to),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    key: ValueKey('argument-$from-$arity-$argument'),
                    initialValue: argument,
                    decoration: const InputDecoration(
                      labelText: 'Ordre de l’argument',
                    ),
                    items: List.generate(
                      arity,
                      (index) => DropdownMenuItem(
                        value: index + 1,
                        child: Text('Argument ${index + 1}'),
                      ),
                    ),
                    onChanged: (value) =>
                        setDialogState(() => argument = value ?? argument),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Annuler'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(
                  context,
                  GraphArc(
                    id: existing?.id ?? _id('arc'),
                    from: from,
                    to: to,
                    argument: argument,
                  ),
                ),
                child: const Text('Enregistrer'),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted || result == null) return;
    final duplicate = _graph.arcs.any(
      (arc) =>
          arc.id != result.id &&
          arc.from == result.from &&
          arc.argument == result.argument,
    );
    if (duplicate) {
      setState(() {
        _message =
            'Cette relation possède déjà un argument n°${result.argument}.';
      });
      return;
    }
    // Contrôle du domaine aérien : le type du concept doit correspondre à ce
    // que la relation attend à cette place.
    final problem = AviationDomain.checkArc(_graph, result);
    if (problem != null) {
      setState(() => _message = 'Arc refusé : $problem');
      return;
    }
    _commit(
      _graph.copyWith(
        arcs: existing == null
            ? [..._graph.arcs, result]
            : _graph.arcs
                .map((arc) => arc.id == existing.id ? result : arc)
                .toList(),
      ),
    );
  }

  void _deleteNode(GraphNode node) => _commit(
        _graph.copyWith(
          nodes: _graph.nodes.where((item) => item.id != node.id).toList(),
          arcs: _graph.arcs
              .where((arc) => arc.from != node.id && arc.to != node.id)
              .toList(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final canvas = Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Text(
              '${_graph.nodes.where((n) => n.kind == NodeKind.concept).length} concepts · '
              '${_graph.nodes.where((n) => n.kind == NodeKind.relation).length} relations · '
              '${_graph.arcs.length} arcs',
              style: const TextStyle(color: AirColors.muted, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 14),
        GraphCanvas(
          graph: _graph,
          height: widget.compact ? 320 : 430,
          highlightedNodes: widget.highlightedNodes,
          highlightedArcs: widget.highlightedArcs,
          onNodeTap: (node) => _showNodeDialog(node: node),
          onNodeMoveStart: (_) {
            if (!_dragging) {
              _undo.add(_graph);
              _redo.clear();
              _dragging = true;
            }
          },
          onNodeMoveEnd: () {
            _dragging = false;
            widget.onChanged(_graph);
          },
          onNodeMoved: (node) {
            setState(
              () => _graph = _graph.copyWith(
                nodes: _graph.nodes
                    .map((item) => item.id == node.id ? node : item)
                    .toList(),
              ),
            );
          },
        ),
      ],
    );

    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: () => _showNodeDialog(),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Ajouter un élément'),
        ),
        const SizedBox(height: 9),
        OutlinedButton.icon(
          onPressed: _showArcDialog,
          icon: const Icon(Icons.arrow_right_alt, size: 20),
          label: const Text('Ajouter un arc numéroté'),
        ),
        const SizedBox(height: 18),
        Text('Éléments', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 7),
        if (_graph.nodes.isEmpty)
          const Text(
            'Aucun élément.',
            style: TextStyle(color: AirColors.muted),
          ),
        for (final node in _graph.nodes)
          _ElementRow(
            title: node.label,
            subtitle: node.kind == NodeKind.concept
                ? '${node.type} : ${node.referent ?? '*'}'
                : 'Relation',
            icon: node.kind == NodeKind.concept
                ? Icons.crop_16_9
                : Icons.circle_outlined,
            onEdit: () => _showNodeDialog(node: node),
            onDelete: () => _deleteNode(node),
          ),
        const SizedBox(height: 14),
        Text('Arcs', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 7),
        for (final arc in _graph.arcs)
          _ElementRow(
            title:
                '${_graph.node(arc.from).label} — ${arc.argument} → ${_graph.node(arc.to).label}',
            subtitle: 'Argument n°${arc.argument}',
            icon: Icons.arrow_right_alt,
            onEdit: () => _showArcDialog(existing: arc),
            onDelete: () => _commit(
              _graph.copyWith(
                arcs: _graph.arcs.where((item) => item.id != arc.id).toList(),
              ),
            ),
          ),
      ],
    );

    return SectionCard(
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 850) {
                return Column(
                  children: [canvas, const SizedBox(height: 20), controls],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: canvas),
                  const SizedBox(width: 22),
                  SizedBox(width: 285, child: controls),
                ],
              );
            },
          ),
          if (_message != null) ...[
            const SizedBox(height: 15),
            StatusBanner(
              title: _message!.startsWith('Structure valide')
                  ? 'Graphe valide'
                  : 'À vérifier',
              message: _message!,
              success: _message!.startsWith('Structure valide'),
            ),
          ],
          const Divider(height: 34),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _undo.isEmpty ? null : () => _history(true),
                icon: const Icon(Icons.undo),
                label: const Text('Annuler'),
              ),
              TextButton.icon(
                onPressed: _redo.isEmpty ? null : () => _history(false),
                icon: const Icon(Icons.redo),
                label: const Text('Refaire'),
              ),
              TextButton(
                onPressed: _graph.nodes.isEmpty
                    ? null
                    : () => _commit(const ConceptGraph()),
                child: const Text('Tout effacer'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  final issues = <String>{
                    ..._engine.validate(_graph),
                    ...AviationDomain.validate(_graph, requireConnected: true),
                  };
                  setState(() {
                    _message = issues.isEmpty
                        ? 'Structure valide et conforme au domaine aérien.'
                        : issues.join('\n');
                  });
                },
                icon: const Icon(Icons.check, size: 17),
                label: const Text('Valider'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const SoftInfo(
            child: Text(
              'Rectangle = concept (type + référent). Ovale = relation. '
              'Chaque flèche part d’une relation vers un concept et son numéro fixe l’ordre des arguments. '
              'Les types et relations sont choisis dans le domaine aérien.',
            ),
          ),
        ],
      ),
    );
  }
}

class _ElementRow extends StatelessWidget {
  const _ElementRow({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onEdit,
    required this.onDelete,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(10, 7, 4, 7),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFBFD),
          border: Border.all(color: AirColors.border),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: AirColors.muted),
            const SizedBox(width: 8),
            Expanded(
              child: Tooltip(
                message: '$title · $subtitle',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AirColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: 'Modifier',
              visualDensity: VisualDensity.compact,
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 16),
            ),
            IconButton(
              tooltip: 'Supprimer',
              visualDensity: VisualDensity.compact,
              onPressed: onDelete,
              icon: const Icon(Icons.close, size: 16),
            ),
          ],
        ),
      );
}
