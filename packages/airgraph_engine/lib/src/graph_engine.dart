import 'graph.dart';
import 'type_hierarchy.dart';

/// Une projection : à quel élément des connaissances chaque élément de la
/// recherche correspond (concepts et relations, puis arcs).
class ProjectionSolution {
  const ProjectionSolution({
    required this.nodeMapping,
    required this.arcMapping,
  });

  final Map<String, String> nodeMapping;
  final Map<String, String> arcMapping;
}

class ProjectionResult {
  const ProjectionResult({
    required this.exists,
    this.nodeMapping = const {},
    this.arcMapping = const {},
    this.explanation = '',
    this.solutions = const [],
    this.trace = const [],
  });

  final bool exists;

  /// Première projection trouvée (vide s'il n'y en a pas).
  final Map<String, String> nodeMapping;
  final Map<String, String> arcMapping;
  final String explanation;

  /// Toutes les projections trouvées (limitées à [GraphEngine.maxSolutions]).
  final List<ProjectionSolution> solutions;

  /// Journal de la recherche par retour arrière, une ligne par essai.
  final List<String> trace;
}

class GraphEngine {
  const GraphEngine({this.hierarchy = TypeHierarchy.aviation});

  final TypeHierarchy hierarchy;

  /// Nombre maximal de projections mémorisées.
  static const maxSolutions = 50;

  /// Nombre maximal de lignes du journal de recherche.
  static const maxTrace = 300;

  List<String> validate(ConceptGraph graph) {
    final issues = <String>[];
    if (graph.nodes.isEmpty) {
      return ['Le graphe est vide.'];
    }
    if (!graph.nodes.any((node) => node.kind == NodeKind.concept)) {
      issues.add('Le graphe doit contenir au moins un concept.');
    }
    final ids = graph.nodes.map((node) => node.id).toSet();
    if (ids.length != graph.nodes.length) issues.add('Identifiants dupliqués.');
    final arcIds = graph.arcs.map((arc) => arc.id).toSet();
    if (arcIds.length != graph.arcs.length) {
      issues.add('Identifiants d’arcs dupliqués.');
    }
    for (final arc in graph.arcs) {
      if (!ids.contains(arc.from) || !ids.contains(arc.to)) {
        issues.add('Arc ${arc.id} relié à un élément absent.');
        continue;
      }
      if (arc.argument < 1) issues.add('Ordre d’argument invalide.');
      if (graph.node(arc.from).kind != NodeKind.relation ||
          graph.node(arc.to).kind != NodeKind.concept) {
        issues.add(
          'Un arc d’argument doit partir d’une relation vers un concept.',
        );
      }
    }
    for (final relation in graph.nodes.where(
      (node) => node.kind == NodeKind.relation,
    )) {
      final arguments =
          graph.arcs.where((arc) => arc.from == relation.id).toList();
      if (arguments.isEmpty) {
        issues.add('La relation ${relation.label} ne possède aucun argument.');
      }
      if (arguments.map((arc) => arc.argument).toSet().length !=
          arguments.length) {
        issues.add(
          'Deux arguments de ${relation.label} utilisent le même numéro.',
        );
      }
      final order = arguments.map((arc) => arc.argument).toList()..sort();
      final expected = List.generate(arguments.length, (index) => index + 1);
      if (order.join(',') != expected.join(',')) {
        issues.add(
          'Les arguments de ${relation.label} doivent être numérotés sans interruption à partir de 1.',
        );
      }
    }
    return issues;
  }

  ProjectionResult project(ConceptGraph query, ConceptGraph knowledge) {
    final queryIssues = validate(query);
    final targetIssues = validate(knowledge);
    if (queryIssues.isNotEmpty || targetIssues.isNotEmpty) {
      return ProjectionResult(
        exists: false,
        explanation: [...queryIssues, ...targetIssues].join(' '),
      );
    }
    final mapping = <String, String>{};
    final queryNodes = [...query.nodes]..sort(
        (a, b) => _candidates(query, knowledge, a).length.compareTo(
              _candidates(query, knowledge, b).length,
            ),
      );
    final trace = <String>[];
    final found = <Map<String, String>>[];
    var truncated = false;

    void log(String line) {
      if (trace.length < maxTrace) {
        trace.add(line);
      } else if (!truncated) {
        truncated = true;
        trace.add('… la suite des étapes est tronquée.');
      }
    }

    void search(int index) {
      if (found.length >= maxSolutions) return;
      final pad = '  ' * index;
      if (index == queryNodes.length) {
        found.add(Map<String, String>.of(mapping));
        log('${pad}Tous les éléments sont placés : projection n°${found.length} trouvée.');
        return;
      }
      final source = queryNodes[index];
      final candidates = _candidates(query, knowledge, source);
      if (candidates.isEmpty) {
        log('${pad}Aucun candidat pour ${_describe(source)}.');
        return;
      }
      for (final target in candidates) {
        mapping[source.id] = target.id;
        if (_partialArcsMatch(query, knowledge, mapping)) {
          log('${pad}Essai ${_describe(source)} → ${_describe(target)} : compatible.');
          search(index + 1);
        } else {
          log('${pad}Essai ${_describe(source)} → ${_describe(target)} : refusé, un lien ne correspond pas. Retour arrière.');
        }
        mapping.remove(source.id);
        if (found.length >= maxSolutions) return;
      }
    }

    search(0);

    if (found.isEmpty) {
      return ProjectionResult(
        exists: false,
        explanation: _diagnose(query, knowledge),
        trace: List<String>.unmodifiable(trace),
      );
    }
    final solutions = [
      for (final nodeMap in found)
        ProjectionSolution(
          nodeMapping: Map<String, String>.unmodifiable(nodeMap),
          arcMapping: Map<String, String>.unmodifiable(
            _mapArcs(query, knowledge, nodeMap),
          ),
        ),
    ];
    final first = solutions.first;
    final count = found.length >= maxSolutions
        ? '$maxSolutions ou plus'
        : '${found.length}';
    return ProjectionResult(
      exists: true,
      nodeMapping: first.nodeMapping,
      arcMapping: first.arcMapping,
      solutions: List<ProjectionSolution>.unmodifiable(solutions),
      trace: List<String>.unmodifiable(trace),
      explanation:
          '${first.nodeMapping.length} éléments et ${first.arcMapping.length} arcs correspondent. Nombre de projections : $count.',
    );
  }

  /// Explique précisément pourquoi aucune projection n'existe : élément
  /// absent, individu différent, ou liens qui ne correspondent pas.
  String _diagnose(ConceptGraph query, ConceptGraph knowledge) {
    final reasons = <String>[];
    final candidates = <String, List<GraphNode>>{
      for (final node in query.nodes)
        node.id: _candidates(query, knowledge, node),
    };
    for (final node in query.nodes) {
      if (candidates[node.id]!.isNotEmpty) continue;
      if (node.kind == NodeKind.relation) {
        final sameLabel = knowledge.nodes
            .where(
              (target) =>
                  target.kind == NodeKind.relation &&
                  hierarchy.isSameOrSubrelation(target.label, node.label),
            )
            .toList();
        if (sameLabel.isEmpty) {
          reasons.add(
            'La relation « ${node.label} » n’existe pas dans les connaissances.',
          );
        } else {
          final found = sameLabel
              .map((target) => _arity(knowledge, target.id))
              .toSet()
              .join(', ');
          reasons.add(
            'La relation « ${node.label} » existe dans les connaissances, mais avec $found arguments au lieu de ${_arity(query, node.id)}.',
          );
        }
        continue;
      }
      final sameType = knowledge.nodes
          .where(
            (target) =>
                target.kind == NodeKind.concept &&
                hierarchy.isSameOrSubtype(target.type, node.type),
          )
          .toList();
      if (sameType.isEmpty) {
        reasons.add(
          'Aucun concept de type ${node.type} (ni de sous-type) dans les connaissances pour « ${node.label} ».',
        );
      } else {
        final found = sameType.map((t) => t.referent ?? '*').toSet().join(', ');
        reasons.add(
          'Le concept [${node.type} : ${node.referent}] cherche l’individu « ${node.referent} », mais les connaissances contiennent seulement : $found.',
        );
      }
    }
    if (reasons.isNotEmpty) return reasons.join('\n');

    for (final arc in query.arcs) {
      final from = query.node(arc.from);
      final to = query.node(arc.to);
      var exact = false;
      var otherPlace = false;
      for (final source in candidates[arc.from]!) {
        for (final target in candidates[arc.to]!) {
          for (final candidate in knowledge.arcs) {
            if (candidate.from != source.id || candidate.to != target.id) {
              continue;
            }
            if (candidate.argument == arc.argument) {
              exact = true;
            } else {
              otherPlace = true;
            }
          }
        }
      }
      if (exact) continue;
      if (otherPlace) {
        reasons.add(
          '« ${from.label} » est bien relié à « ${to.label} » dans les connaissances, mais pas à la même place : l’ordre des arguments n’est pas respecté (argument n°${arc.argument} attendu).',
        );
      } else {
        reasons.add(
          'Aucun lien entre « ${from.label} » et « ${to.label} » (argument n°${arc.argument}) dans les connaissances.',
        );
      }
    }
    if (reasons.isEmpty) {
      reasons.add(
        'Chaque élément existe séparément, mais aucune combinaison ne respecte tous les liens à la fois.',
      );
    }
    return reasons.join('\n');
  }

  int _arity(ConceptGraph graph, String relationId) =>
      graph.arcs.where((arc) => arc.from == relationId).length;

  /// Éléments des connaissances compatibles avec [source] : même nature,
  /// type ou sous-type, même individu, même nom et même nombre d'arguments
  /// pour une relation.
  List<GraphNode> _candidates(
    ConceptGraph query,
    ConceptGraph knowledge,
    GraphNode source,
  ) {
    return knowledge.nodes.where((target) {
      if (!_matches(source, target)) return false;
      if (source.kind == NodeKind.relation) {
        return _arity(query, source.id) == _arity(knowledge, target.id);
      }
      return true;
    }).toList();
  }

  String _describe(GraphNode node) => node.kind == NodeKind.concept
      ? '[${node.type} : ${node.referent ?? '*'}]'
      : '(${node.label})';

  Map<String, String> _mapArcs(
    ConceptGraph query,
    ConceptGraph knowledge,
    Map<String, String> mapping,
  ) {
    final result = <String, String>{};
    for (final sourceArc in query.arcs) {
      for (final arc in knowledge.arcs) {
        if (arc.from == mapping[sourceArc.from] &&
            arc.to == mapping[sourceArc.to] &&
            arc.argument == sourceArc.argument) {
          result[sourceArc.id] = arc.id;
          break;
        }
      }
    }
    return result;
  }

  bool _matches(GraphNode source, GraphNode target) {
    if (source.kind != target.kind) return false;
    if (source.kind == NodeKind.relation) {
      return hierarchy.isSameOrSubrelation(target.label, source.label);
    }
    if (!hierarchy.isSameOrSubtype(target.type, source.type)) return false;
    if (!source.isGeneric && source.referent != target.referent) return false;
    return true;
  }

  bool _partialArcsMatch(
    ConceptGraph query,
    ConceptGraph target,
    Map<String, String> mapping,
  ) {
    for (final arc in query.arcs) {
      if (!mapping.containsKey(arc.from) || !mapping.containsKey(arc.to)) {
        continue;
      }
      final found = target.arcs.any(
        (candidate) =>
            candidate.from == mapping[arc.from] &&
            candidate.to == mapping[arc.to] &&
            candidate.argument == arc.argument,
      );
      if (!found) return false;
    }
    return true;
  }

  ConceptGraph generalizeType(
    ConceptGraph graph,
    String nodeId,
    String supertype,
  ) {
    final node = graph.node(nodeId);
    if (node.kind != NodeKind.concept ||
        !hierarchy.isSameOrSubtype(node.type, supertype)) {
      throw ArgumentError('$supertype n’est pas un supertype de ${node.type}.');
    }
    return graph.copyWith(
      nodes: graph.nodes
          .map(
            (item) => item.id == nodeId
                ? item.copyWith(
                    type: supertype,
                    label: item.label == item.type ? supertype : item.label,
                  )
                : item,
          )
          .toList(),
    );
  }

  ConceptGraph generalizeReferent(ConceptGraph graph, String nodeId) =>
      graph.copyWith(
        nodes: graph.nodes
            .map(
              (item) => item.id == nodeId
                  ? item.copyWith(
                      referent: '*',
                      label:
                          item.label == item.referent ? item.type : item.label,
                    )
                  : item,
            )
            .toList(),
      );

  ConceptGraph specializeType(
    ConceptGraph graph,
    String nodeId,
    String subtype,
  ) {
    final node = graph.node(nodeId);
    if (node.kind != NodeKind.concept ||
        !hierarchy.isSameOrSubtype(subtype, node.type)) {
      throw ArgumentError('$subtype n’est pas un sous-type de ${node.type}.');
    }
    return graph.copyWith(
      nodes: graph.nodes
          .map(
            (item) => item.id == nodeId
                ? item.copyWith(
                    type: subtype,
                    label: item.label == item.type ? subtype : item.label,
                  )
                : item,
          )
          .toList(),
    );
  }

  /// Jointure de deux graphes. Par défaut, seuls les concepts identiques
  /// (même type, même référent) sont fusionnés. Avec [restrict], deux concepts
  /// du même individu dont les types sont liés par la hiérarchie sont aussi
  /// fusionnés, en gardant le type le plus précis (jointure par restriction).
  ConceptGraph join(
    ConceptGraph left,
    ConceptGraph right, {
    bool restrict = false,
  }) {
    final mergedNodes = [...left.nodes];
    final rightToMerged = <String, String>{};
    final usedIds = left.nodes.map((node) => node.id).toSet();
    for (final node in right.nodes) {
      final existing = mergedNodes.indexWhere(
        (candidate) =>
            candidate.kind == NodeKind.concept &&
            node.kind == NodeKind.concept &&
            ((!candidate.isGeneric &&
                    !node.isGeneric &&
                    candidate.type == node.type &&
                    candidate.referent == node.referent) ||
                (restrict &&
                    !candidate.isGeneric &&
                    !node.isGeneric &&
                    candidate.referent == node.referent &&
                    (hierarchy.isSameOrSubtype(candidate.type, node.type) ||
                        hierarchy.isSameOrSubtype(node.type, candidate.type)))),
      );
      if (existing >= 0) {
        final kept = mergedNodes[existing];
        rightToMerged[node.id] = kept.id;
        if (kept.type != node.type &&
            hierarchy.isSameOrSubtype(node.type, kept.type)) {
          mergedNodes[existing] = kept.copyWith(
            type: node.type,
            label: kept.label == kept.type ? node.type : kept.label,
          );
        }
      } else {
        var nextId = node.id;
        var suffix = 2;
        while (usedIds.contains(nextId)) {
          nextId = '${node.id}-$suffix';
          suffix++;
        }
        usedIds.add(nextId);
        final added = nextId == node.id
            ? node
            : GraphNode(
                id: nextId,
                label: node.label,
                kind: node.kind,
                position: node.position,
                type: node.type,
                referent: node.referent,
              );
        mergedNodes.add(added);
        rightToMerged[node.id] = nextId;
      }
    }
    final mergedArcs = [...left.arcs];
    final usedArcIds = left.arcs.map((arc) => arc.id).toSet();
    for (final arc in right.arcs) {
      var nextId = arc.id;
      var suffix = 2;
      while (usedArcIds.contains(nextId)) {
        nextId = '${arc.id}-$suffix';
        suffix++;
      }
      usedArcIds.add(nextId);
      mergedArcs.add(
        GraphArc(
          id: nextId,
          from: rightToMerged[arc.from] ?? arc.from,
          to: rightToMerged[arc.to] ?? arc.to,
          argument: arc.argument,
        ),
      );
    }
    return simplifyDuplicates(
      ConceptGraph(nodes: mergedNodes, arcs: mergedArcs),
    );
  }

  ConceptGraph simplifyDuplicates(ConceptGraph graph) {
    final relationKeys = <String, String>{};
    final removeNodes = <String>{};
    final redirect = <String, String>{};
    for (final relation in graph.nodes.where(
      (node) => node.kind == NodeKind.relation,
    )) {
      final args = graph.arcs
          .where((arc) => arc.from == relation.id)
          .map((arc) => '${arc.argument}:${arc.to}')
          .toList()
        ..sort();
      final key = '${relation.label}|${args.join(',')}';
      final existing = relationKeys[key];
      if (existing == null) {
        relationKeys[key] = relation.id;
      } else {
        removeNodes.add(relation.id);
        redirect[relation.id] = existing;
      }
    }
    final uniqueArcs = <String, GraphArc>{};
    for (final arc in graph.arcs) {
      if (removeNodes.contains(arc.from)) continue;
      final normalized = arc.copyWith(
        from: redirect[arc.from] ?? arc.from,
        to: redirect[arc.to] ?? arc.to,
      );
      uniqueArcs['${normalized.from}|${normalized.to}|${normalized.argument}'] =
          normalized;
    }
    return ConceptGraph(
      nodes:
          graph.nodes.where((node) => !removeNodes.contains(node.id)).toList(),
      arcs: uniqueArcs.values.toList(),
    );
  }
}
