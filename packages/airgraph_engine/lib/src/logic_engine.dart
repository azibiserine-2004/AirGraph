import 'graph.dart';
import 'type_hierarchy.dart';

class LogicTranslation {
  const LogicTranslation({required this.formula, required this.variables});
  final String formula;
  final Map<String, String> variables;
}

class LogicEngine {
  const LogicEngine();

  String _predicate(String value) {
    final normalized = value
        .replaceAll('é', 'e')
        .replaceAll('è', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('à', 'a')
        .replaceAll('â', 'a')
        .replaceAll('î', 'i')
        .replaceAll('ï', 'i')
        .replaceAll('ô', 'o')
        .replaceAll('ù', 'u')
        .replaceAll('û', 'u')
        .replaceAll('ç', 'c');
    final ascii = normalized
        .replaceAll('É', 'E')
        .replaceAll('È', 'E')
        .replaceAll('Ê', 'E')
        .replaceAll('À', 'A')
        .replaceAll('Â', 'A')
        .replaceAll('Î', 'I')
        .replaceAll('Ï', 'I')
        .replaceAll('Ô', 'O')
        .replaceAll('Ù', 'U')
        .replaceAll('Û', 'U')
        .replaceAll('Ç', 'C');
    return ascii
        .split(RegExp(r'[^A-Za-z0-9]+'))
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join();
  }

  String _constant(String value) => _predicate(value).toLowerCase();

  LogicTranslation translate(ConceptGraph graph) {
    final variables = <String, String>{};
    var index = 0;
    for (final concept in graph.nodes.where(
      (node) => node.kind == NodeKind.concept,
    )) {
      variables[concept.id] = concept.isGeneric
          ? index < 3
              ? String.fromCharCode(120 + index++)
              : 'x${++index}'
          : _constant(concept.referent!);
    }
    final atoms = <String>[];
    for (final concept in graph.nodes.where(
      (node) => node.kind == NodeKind.concept,
    )) {
      atoms.add('${_predicate(concept.type)}(${variables[concept.id]})');
    }
    for (final relation in graph.nodes.where(
      (node) => node.kind == NodeKind.relation,
    )) {
      final args = graph.arcs.where((arc) => arc.from == relation.id).toList()
        ..sort((a, b) => a.argument.compareTo(b.argument));
      if (args.isEmpty || args.any((arc) => !variables.containsKey(arc.to))) {
        throw ArgumentError(
          'La relation ${relation.label} doit pointer vers des concepts.',
        );
      }
      atoms.add(
        '${_predicate(relation.label)}(${args.map((arc) => variables[arc.to]).join(', ')})',
      );
    }
    final quantified = graph.nodes
        .where((node) => node.kind == NodeKind.concept && node.isGeneric)
        .map((node) => variables[node.id])
        .join(', ');
    final body = atoms.join(' ∧ ');
    return LogicTranslation(
      formula: quantified.isEmpty ? body : '∃$quantified ($body)',
      variables: variables,
    );
  }

  List<String> hierarchyRules(TypeHierarchy hierarchy) =>
      hierarchy.parentByType.entries
          .map(
            (entry) =>
                '∀x (${_predicate(entry.key)}(x) → ${_predicate(entry.value)}(x))',
          )
          .toList();
}
