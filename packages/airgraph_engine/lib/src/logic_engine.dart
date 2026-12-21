import 'graph.dart';
import 'type_hierarchy.dart';

class LogicTranslation {
  const LogicTranslation({required this.formula, required this.variables});
  final String formula;
  final Map<String, String> variables;
}

/// Résultat de la vérification « la formule de Q se déduit de celle de K ».
class EntailmentResult {
  const EntailmentResult({
    required this.entailed,
    required this.steps,
    required this.binding,
  });
  final bool entailed;
  final List<String> steps;

  /// Variable de Q -> constante de K qui la satisfait.
  final Map<String, String> binding;
}

class _Atom {
  const _Atom(this.predicate, this.args);
  final String predicate;
  final List<String> args;
  String get key => '$predicate(${args.join(',')})';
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

  String _constant(String value) {
    final normalized = value
        .trim()
        .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
        .replaceAll('é', 'e')
        .replaceAll('è', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('ë', 'e')
        .replaceAll('à', 'a')
        .replaceAll('â', 'a')
        .replaceAll('ä', 'a')
        .replaceAll('î', 'i')
        .replaceAll('ï', 'i')
        .replaceAll('ô', 'o')
        .replaceAll('ö', 'o')
        .replaceAll('ù', 'u')
        .replaceAll('û', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r'\s+'), '')
        .toLowerCase();
    return normalized;
  }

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

  List<String> hierarchyRules(TypeHierarchy hierarchy) => [
        ...hierarchy.parentByType.entries.map(
          (entry) =>
              '∀x (${_predicate(entry.key)}(x) → ${_predicate(entry.value)}(x))',
        ),
        ...hierarchy.relationParent.entries.map(
          (entry) =>
              '∀x, y (${_predicate(entry.key)}(x, y) → ${_predicate(entry.value)}(x, y))',
        ),
      ];

  List<_Atom> _atoms(ConceptGraph graph, Map<String, String> terms) {
    final atoms = <_Atom>[];
    for (final node in graph.nodes.where((n) => n.kind == NodeKind.concept)) {
      atoms.add(_Atom('type:${node.type}', [terms[node.id]!]));
    }
    for (final relation in graph.nodes.where(
      (n) => n.kind == NodeKind.relation,
    )) {
      final args = graph.arcs.where((arc) => arc.from == relation.id).toList()
        ..sort((a, b) => a.argument.compareTo(b.argument));
      if (args.isEmpty || args.any((arc) => !terms.containsKey(arc.to))) {
        throw ArgumentError(
          'La relation ${relation.label} doit pointer vers des concepts.',
        );
      }
      atoms.add(
        _Atom('rel:${relation.label}', [for (final a in args) terms[a.to]!]),
      );
    }
    return atoms;
  }

  /// Vérifie logiquement que formule(Q) se déduit de formule(K) et des règles
  /// de hiérarchie. Les ∃ de K deviennent des constantes (skolémisation) ; les ∃
  /// de Q sont des variables à instancier. C'est la « preuve » logique qui doit
  /// concorder avec la projection.
  EntailmentResult entails(
    ConceptGraph knowledge,
    ConceptGraph query,
    TypeHierarchy hierarchy,
  ) {
    final steps = <String>[];
    // 1. Termes de K : constantes (individus) ou constantes de Skolem.
    final kTerms = <String, String>{};
    var sk = 0;
    for (final n in knowledge.nodes.where((n) => n.kind == NodeKind.concept)) {
      kTerms[n.id] = n.isGeneric ? 'sk${++sk}' : _constant(n.referent!);
    }
    final facts = <String, _Atom>{};
    void add(_Atom atom) => facts.putIfAbsent(atom.key, () => atom);
    for (final atom in _atoms(knowledge, kTerms)) {
      add(atom);
    }
    steps.add(
      'Faits de K : ${facts.values.map(_show).join(' ∧ ')}.',
    );
    // 2. Saturation par les règles de hiérarchie.
    final derived = <String>[];
    for (final atom in List<_Atom>.from(facts.values)) {
      if (atom.predicate.startsWith('type:')) {
        final type = atom.predicate.substring(5);
        for (final up in hierarchy.ancestors(type)) {
          final before = facts.length;
          add(_Atom('type:$up', atom.args));
          if (facts.length > before) {
            derived.add('${_predicate(up)}(${atom.args.first})');
          }
        }
      } else {
        final rel = atom.predicate.substring(4);
        for (final up in hierarchy.relationAncestors(rel)) {
          final before = facts.length;
          add(_Atom('rel:$up', atom.args));
          if (facts.length > before) {
            derived.add('${_predicate(up)}(${atom.args.join(', ')})');
          }
        }
      }
    }
    if (derived.isNotEmpty) {
      steps.add('Déduit par la hiérarchie : ${derived.join(', ')}.');
    }
    // 3. Termes de Q : variables (∃) ou constantes.
    final qTerms = <String, String>{};
    final variables = <String>{};
    var v = 0;
    for (final n in query.nodes.where((n) => n.kind == NodeKind.concept)) {
      if (n.isGeneric) {
        final name = '?${++v}';
        variables.add(name);
        qTerms[n.id] = name;
      } else {
        qTerms[n.id] = _constant(n.referent!);
      }
    }
    final goals = _atoms(query, qTerms);
    steps.add('Formule de Q à déduire : ${goals.map(_show).join(' ∧ ')}.');
    // 4. Recherche d'une substitution (retour arrière).
    final binding = <String, String>{};
    bool search(int index) {
      if (index == goals.length) return true;
      final goal = goals[index];
      for (final fact in facts.values) {
        if (fact.predicate != goal.predicate ||
            fact.args.length != goal.args.length) {
          continue;
        }
        final added = <String>[];
        var ok = true;
        for (var i = 0; i < goal.args.length && ok; i++) {
          final term = goal.args[i];
          if (variables.contains(term)) {
            final bound = binding[term];
            if (bound == null) {
              binding[term] = fact.args[i];
              added.add(term);
            } else if (bound != fact.args[i]) {
              ok = false;
            }
          } else if (term != fact.args[i]) {
            ok = false;
          }
        }
        if (ok && search(index + 1)) return true;
        for (final name in added) {
          binding.remove(name);
        }
      }
      return false;
    }

    final found = search(0);
    if (found) {
      steps.add(
        binding.isEmpty
            ? 'Chaque atome de Q est un fait de K : Q est déduit.'
            : 'Substitution trouvée : ${binding.entries.map((e) => '${e.key} := ${e.value}').join(', ')}. Q est déduit.',
      );
    } else {
      steps.add(
          'Aucune substitution ne rend tous les atomes de Q vrais dans K : Q n’est pas déduit.');
    }
    return EntailmentResult(
      entailed: found,
      steps: steps,
      binding: Map<String, String>.from(binding),
    );
  }

  String _show(_Atom atom) {
    final name = _predicate(
      atom.predicate.substring(atom.predicate.indexOf(':') + 1),
    );
    return '$name(${atom.args.join(', ')})';
  }

  /// Construit un graphe à partir d'une formule de la forme
  /// `∃x, y (Passager(x) ∧ Avion(y) ∧ Transporte(x, y))` (traduction inverse).
  /// Lève une [ArgumentError] avec un message clair si la formule est invalide.
  ConceptGraph graphFromFormula(
    String formula,
    TypeHierarchy hierarchy,
    List<String> types,
    List<String> relations,
  ) {
    var text = formula.trim();
    if (text.isEmpty) throw ArgumentError('La formule est vide.');
    final quantified = <String>{};
    if (text.startsWith('∃')) {
      final open = text.indexOf('(');
      if (open < 0) throw ArgumentError('Il manque la parenthèse après ∃.');
      for (final name in text.substring(1, open).split(',')) {
        if (name.trim().isNotEmpty) quantified.add(name.trim());
      }
      text = text.substring(open + 1).trim();
      if (!text.endsWith(')')) {
        throw ArgumentError('Il manque la parenthèse fermante finale.');
      }
      text = text.substring(0, text.length - 1);
    }
    final typeByPredicate = {for (final t in types) _predicate(t): t};
    final relationByPredicate = {for (final r in relations) _predicate(r): r};
    final atomPattern = RegExp(r'^\s*([A-Za-z0-9_]+)\s*\(([^()]*)\)\s*$');
    final typeAtoms = <String, List<String>>{};
    final relationAtoms = <MapEntry<String, List<String>>>[];
    final order = <String>[];
    for (final part in text.split(RegExp(r'[∧&^]'))) {
      final match = atomPattern.firstMatch(part);
      if (match == null) {
        throw ArgumentError(
            'Atome illisible : « ${part.trim()} ». Écrivez par exemple Passager(x).');
      }
      final predicate = match.group(1)!;
      final args = match.group(2)!.split(',').map((a) => a.trim()).toList();
      if (args.any((a) => a.isEmpty)) {
        throw ArgumentError('Un argument est vide dans ${part.trim()}.');
      }
      for (final a in args) {
        if (!order.contains(a)) order.add(a);
      }
      if (typeByPredicate.containsKey(predicate) && args.length == 1) {
        typeAtoms
            .putIfAbsent(args.first, () => [])
            .add(typeByPredicate[predicate]!);
      } else if (relationByPredicate.containsKey(predicate)) {
        relationAtoms.add(MapEntry(relationByPredicate[predicate]!, args));
      } else {
        throw ArgumentError(
          'Le prédicat « $predicate » n’est ni un type ni une relation du domaine.',
        );
      }
    }
    bool isVariable(String name) =>
        quantified.contains(name) || RegExp(r'^[xyz]\d*$').hasMatch(name);
    final nodes = <GraphNode>[];
    final ids = <String, String>{};
    for (final name in order) {
      final candidates = typeAtoms[name];
      if (candidates == null) {
        throw ArgumentError(
          '« $name » n’a pas de type : ajoutez par exemple Passager($name).',
        );
      }
      candidates.sort(
        (a, b) => hierarchy
            .ancestors(b)
            .length
            .compareTo(hierarchy.ancestors(a).length),
      );
      final type = candidates.first;
      final id = 'c${ids.length + 1}';
      ids[name] = id;
      final generic = isVariable(name);
      final referent =
          generic ? '*' : '${name[0].toUpperCase()}${name.substring(1)}';
      nodes.add(
        GraphNode(
          id: id,
          label: generic ? type : referent,
          kind: NodeKind.concept,
          type: type,
          referent: referent,
          position: GraphPoint(60.0 + 190.0 * (ids.length - 1), 60),
        ),
      );
    }
    final arcs = <GraphArc>[];
    for (var r = 0; r < relationAtoms.length; r++) {
      final entry = relationAtoms[r];
      final targets = entry.value.map((a) => ids[a]!).toList();
      final xs = [
        for (final a in entry.value)
          nodes.firstWhere((n) => n.id == ids[a]).position.dx,
      ];
      final id = 'r${r + 1}';
      nodes.add(
        GraphNode(
          id: id,
          label: entry.key,
          kind: NodeKind.relation,
          position: GraphPoint(
              xs.reduce((a, b) => a + b) / xs.length, 190.0 + 20.0 * r),
        ),
      );
      for (var i = 0; i < targets.length; i++) {
        arcs.add(
          GraphArc(
              id: 'a${arcs.length + 1}',
              from: id,
              to: targets[i],
              argument: i + 1),
        );
      }
    }
    return ConceptGraph(nodes: nodes, arcs: arcs);
  }
}
