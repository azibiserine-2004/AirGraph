import 'package:airgraph_engine/airgraph_engine.dart';

/// Graphes mémorisés pour pouvoir passer d'un écran à l'autre.
abstract final class SharedGraphs {
  /// Dernier graphe construit dans l'écran « Représentation ».
  static ConceptGraph representation = const ConceptGraph();

  /// Graphe d'origine de l'écran « Généralisation et spécialisation ».
  static ConceptGraph original = const ConceptGraph();

  /// Graphe actuel (après transformation) de ce même écran.
  static ConceptGraph transformed = const ConceptGraph();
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
  static int? arityOf(String relationLabel) => signatureOf(relationLabel)?.length;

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
  static List<String> validate(ConceptGraph graph) {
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
            '« ${relation.label} » : l’argument ${i + 1} '
            '(${signature[i]}) est manquant.',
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
    return problems;
  }
}