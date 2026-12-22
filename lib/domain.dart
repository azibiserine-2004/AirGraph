import 'package:airgraph_engine/airgraph_engine.dart';

/// Graphes mémorisés pour pouvoir passer d'un écran à l'autre.
abstract final class SharedGraphs {
  /// Dernier graphe construit dans l'écran « Représentation ».
  static ConceptGraph representation = const ConceptGraph();

  /// Graphe d'origine de l'écran « Généralisation et spécialisation ».
  static ConceptGraph original = const ConceptGraph();

  /// Graphe actuel (après transformation) de ce même écran.
  static ConceptGraph transformed = const ConceptGraph();

  /// État persistant des écrans lors des changements de menu.
  static ConceptGraph projectionQuery = const ConceptGraph();
  static ConceptGraph projectionKnowledge = const ConceptGraph();
  static ConceptGraph projectionFact = const ConceptGraph();
}

/// Vocabulaire du domaine du transport aérien (le « support » des graphes
/// conceptuels) : types autorisés et signatures des relations.
abstract final class AviationDomain {
  static const conceptTypes = <String>[
    'Passager',
    'Billet',
    'Compagnie aérienne',
    'Vol',
    'Événement',
    'Aéroport',
    'Moyen de transport',
    'Avion',
    'Avion commercial',
    'Avion cargo',
    'Avion privé',
    'Airbus A320',
    'Boeing 737',
  ];

  /// Relation -> types attendus pour l'argument 1, puis 2.
  static const relationSignatures = <String, List<String>>{
    'Réserve': ['Passager', 'Billet'],
    'Émet': ['Compagnie aérienne', 'Billet'],
    'Transporte': ['Passager', 'Avion'],
    'Subit': ['Vol', 'Événement'],
    'Atterrit à': ['Avion', 'Aéroport'],
    'Embarque sur': ['Passager', 'Avion'],
  };

  static List<String> get relationNames => relationSignatures.keys.toList();

  static String _norm(String value) => value.trim().toLowerCase();

  /// Nom officiel d'un type (ignore majuscules/espaces), ou null s'il
  /// n'existe pas dans le domaine.
  static String? canonicalType(String raw) {
    final key = _norm(raw);
    for (final type in conceptTypes) {
      if (_norm(type) == key) return type;
    }
    return null;
  }

  static MapEntry<String, List<String>>? _relationEntry(String raw) {
    final key = _norm(raw);
    for (final entry in relationSignatures.entries) {
      if (_norm(entry.key) == key) return entry;
    }
    return null;
  }

  /// Types attendus pour chaque argument, ou null si la relation est inconnue.
  static List<String>? signatureOf(String relationLabel) =>
      _relationEntry(relationLabel)?.value;

  /// Nombre d'arguments d'une relation, ou null si elle est inconnue.
  static int? arityOf(String relationLabel) =>
      signatureOf(relationLabel)?.length;

  /// Exemple : « Réserve (1 : Passager, 2 : Billet) ».
  static String describe(String relationLabel) {
    final entry = _relationEntry(relationLabel);
    if (entry == null) return relationLabel;
    final parts = <String>[];
    for (var i = 0; i < entry.value.length; i++) {
      parts.add('${i + 1} : ${entry.value[i]}');
    }
    return '${entry.key} (${parts.join(', ')})';
  }

  /// Deux types sont compatibles s'ils sont identiques ou liés par la
  /// hiérarchie (dans un sens ou dans l'autre, pour accepter les graphes
  /// généralisés).
  static bool _compatible(String actual, String expected) {
    const hierarchy = TypeHierarchy.aviation;
    return actual == expected ||
        hierarchy.ancestors(actual).contains(expected) ||
        hierarchy.ancestors(expected).contains(actual);
  }

  /// Vérifie un arc (relation -> concept). Retourne un message d'erreur,
  /// ou null si l'arc respecte le domaine.
  static String? checkArc(ConceptGraph graph, GraphArc arc) {
    final relation = graph.node(arc.from);
    final target = graph.node(arc.to);
    final signature = signatureOf(relation.label);
    if (signature == null) {
      return 'La relation « ${relation.label} » n’existe pas dans le domaine aérien. '
          'Relations connues : ${relationNames.join(', ')}.';
    }
    if (arc.argument > signature.length) {
      return '${describe(relation.label)} n’a que ${signature.length} arguments.';
    }
    final actual = canonicalType(target.type);
    if (actual == null) {
      return 'Le type « ${target.type} » n’existe pas dans le domaine aérien.';
    }
    final expected = signature[arc.argument - 1];
    if (!_compatible(actual, expected)) {
      return '${describe(relation.label)} : l’argument ${arc.argument} doit être '
          'de type $expected, pas $actual.';
    }
    return null;
  }

  /// Retourne la liste des problèmes. Liste vide = graphe conforme.
  static List<String> validate(
    ConceptGraph graph, {
    bool requireConnected = false,
  }) {
    final problems = <String>[];
    if (graph.nodes.isEmpty) {
      problems.add('Le graphe est vide.');
      return problems;
    }

    for (final node in graph.nodes) {
      if (node.kind != NodeKind.concept) continue;
      if (canonicalType(node.type) == null) {
        problems.add(
          'Le type « ${node.type} » n’existe pas dans le domaine aérien. '
          'Types connus : ${conceptTypes.join(', ')}.',
        );
      }
    }

    final nodeIds = graph.nodes.map((n) => n.id).toSet();
    for (final arc in graph.arcs) {
      if (!nodeIds.contains(arc.from) || !nodeIds.contains(arc.to)) {
        problems.add('Un arc est relié à un élément qui n’existe plus.');
        continue;
      }
      if (graph.node(arc.from).kind != NodeKind.relation ||
          graph.node(arc.to).kind != NodeKind.concept) {
        problems.add(
          'Un arc doit partir d’une relation (ovale) vers un concept (rectangle), '
          'pas entre deux concepts ni entre deux relations.',
        );
      }
    }

    final relations = graph.nodes.where((n) => n.kind == NodeKind.relation);
    for (final relation in relations) {
      final signature = signatureOf(relation.label);
      if (signature == null) {
        problems.add(
          'La relation « ${relation.label} » n’existe pas dans le domaine '
          'aérien. Relations connues : ${relationNames.join(', ')}.',
        );
        continue;
      }
      final arcs = graph.arcs.where((a) => a.from == relation.id).toList();
      if (arcs.isEmpty) {
        problems.add(
          '« ${relation.label} » n’a aucun arc : il manque les flèches qui la relient à ses concepts. '
          'Utilisez « Ajouter un arc numéroté » pour la relier à ${describe(relation.label)}.',
        );
        continue;
      }
      final numbers = arcs.map((x) => x.argument).toList();
      if (numbers.toSet().length != numbers.length) {
        problems.add(
          '« ${relation.label} » a deux arcs avec le même numéro : '
          'chaque argument doit avoir un numéro différent.',
        );
      }
      if (arcs.length > signature.length) {
        problems.add(
          '« ${relation.label} » a ${arcs.length} arguments, '
          'elle en attend ${signature.length}.',
        );
      }
      for (var i = 0; i < signature.length; i++) {
        final matching = arcs.where((a) => a.argument == i + 1).toList();
        if (matching.isEmpty) {
          problems.add(
            '« ${relation.label} » : il manque l’arc numéro ${i + 1} vers un concept de type ${signature[i]} (« Ajouter un arc numéroté »).',
          );
          continue;
        }
        final target = graph.node(matching.first.to);
        final actual = canonicalType(target.type);
        if (actual == null) continue; // déjà signalé plus haut
        if (!_compatible(actual, signature[i])) {
          problems.add(
            '« ${relation.label} » : l’argument ${i + 1} doit être de type '
            '${signature[i]}, pas $actual.',
          );
        }
      }
    }
    if (requireConnected && graph.nodes.length > 1) {
      final linked = <String>{};
      for (final arc in graph.arcs) {
        linked
          ..add(arc.from)
          ..add(arc.to);
      }
      var isolated = false;
      for (final node in graph.nodes) {
        if (linked.contains(node.id)) continue;
        isolated = true;
        problems.add(
          node.kind == NodeKind.concept
              ? '« ${node.type} » n’est relié à aucune relation : un concept seul ne dit rien. Ajoutez une relation et des arcs numérotés.'
              : '« ${node.label} » n’est relié à aucun concept.',
        );
      }
      if (!isolated) {
        final parent = <String, String>{
          for (final n in graph.nodes) n.id: n.id,
        };
        String find(String x) {
          while (parent[x] != x) {
            x = parent[x]!;
          }
          return x;
        }

        for (final arc in graph.arcs) {
          if (parent.containsKey(arc.from) && parent.containsKey(arc.to)) {
            parent[find(arc.from)] = find(arc.to);
          }
        }
        if (graph.nodes.map((n) => find(n.id)).toSet().length > 1) {
          problems.add(
            'Le graphe est en plusieurs morceaux non reliés entre eux : un graphe conceptuel doit être connexe.',
          );
        }
      }
    }
    return problems;
  }
}

/// Base de connaissances unique, partagée entre « Projection » (le graphe de
/// connaissances) et « Raisonnement » (faits, règles, propositions).
abstract final class SharedKnowledge {
  /// Graphe de connaissances : ce que la base sait sous forme de graphe.
  static ConceptGraph graph = const ConceptGraph();

  /// Faits propositionnels connus (M, T, R, C, ...).
  static final Set<String> facts = <String>{};

  /// Propositions et leur signification.
  static final Map<String, String> labels = {
    'M': 'Météo mauvaise',
    'T': 'Panne technique',
    'R': 'Retard',
    'C': 'Correspondance manquée',
  };

  /// Règles de la base (modifiables dans « Raisonnement »).
  static final List<Rule> rules = [...ReasoningEngine.aviationRules];

  static bool loaded = false;

  static void resetRules() {
    rules
      ..clear()
      ..addAll(ReasoningEngine.aviationRules);
  }

  /// Faits lus dans le graphe : un concept [Événement : Retard] donne R, etc.
  static Set<String> factsFromGraph() {
    final found = <String>{};
    for (final node in graph.nodes) {
      if (node.kind != NodeKind.concept ||
          node.type != 'Événement' ||
          node.isGeneric) {
        continue;
      }
      final ref = node.referent!.toLowerCase();
      for (final entry in labels.entries) {
        final label = entry.value.toLowerCase();
        if (label == ref ||
            (ref.length >= 3 && (label.contains(ref) || ref.contains(label)))) {
          found.add(entry.key);
        }
      }
      if (ref.contains('météo') || ref.contains('meteo')) found.add('M');
      if (ref.contains('panne')) found.add('T');
      if (ref.contains('retard')) found.add('R');
      if (ref.contains('correspondance')) found.add('C');
    }
    return found;
  }

  /// Inscrit un fait dans le graphe : [Vol] –(Subit)→ [Événement : …].
  static void recordEvent(String proposition) {
    final name = labels[proposition] ?? proposition;
    final exists = graph.nodes.any(
      (n) =>
          n.kind == NodeKind.concept &&
          n.type == 'Événement' &&
          n.referent == name,
    );
    if (exists) return;
    final baseY = graph.nodes.isEmpty
        ? 40.0
        : graph.nodes.fold<double>(
              0,
              (m, n) => n.position.dy > m ? n.position.dy : m,
            ) +
            120;
    final small = ConceptGraph(
      nodes: [
        GraphNode(
          id: 'ev_v',
          label: 'Vol',
          kind: NodeKind.concept,
          type: 'Vol',
          referent: '*',
          position: GraphPoint(60, baseY),
        ),
        GraphNode(
          id: 'ev_e',
          label: name,
          kind: NodeKind.concept,
          type: 'Événement',
          referent: name,
          position: GraphPoint(300, baseY),
        ),
        GraphNode(
          id: 'ev_r',
          label: 'Subit',
          kind: NodeKind.relation,
          position: GraphPoint(180, baseY + 70),
        ),
      ],
      arcs: const [
        GraphArc(id: 'ev_a1', from: 'ev_r', to: 'ev_v', argument: 1),
        GraphArc(id: 'ev_a2', from: 'ev_r', to: 'ev_e', argument: 2),
      ],
    );
    graph =
        graph.nodes.isEmpty ? small : const GraphEngine().join(graph, small);
  }
}
