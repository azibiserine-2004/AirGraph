import 'package:airgraph_engine/airgraph_engine.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

ConceptGraph _transport({
  String planeType = 'Avion',
  String? planeReferent = '*',
  String relationName = 'Transporte',
}) =>
    ConceptGraph(
      nodes: [
        concept('p', 'Passager', referent: '*', x: 60, y: 60),
        concept('a', planeType, referent: planeReferent, x: 260, y: 60),
        relation('r', relationName, x: 160, y: 190),
      ],
      arcs: const [
        GraphArc(id: 'a1', from: 'r', to: 'p', argument: 1),
        GraphArc(id: 'a2', from: 'r', to: 'a', argument: 2),
      ],
    );

void main() {
  const graphs = GraphEngine();
  const logic = LogicEngine();
  const reasoning = ReasoningEngine();
  const hierarchy = TypeHierarchy.aviation;

  group('hiérarchie des relations', () {
    test('Embarque sur est une sous-relation de Transporte', () {
      expect(
          hierarchy.isSameOrSubrelation('Embarque sur', 'Transporte'), isTrue);
      expect(
          hierarchy.isSameOrSubrelation('Transporte', 'Embarque sur'), isFalse);
    });

    test('la projection accepte une sous-relation, pas l’inverse', () {
      final general = _transport();
      final precise = _transport(relationName: 'Embarque sur');
      expect(graphs.project(general, precise).exists, isTrue);
      expect(graphs.project(precise, general).exists, isFalse);
    });

    test('les règles de hiérarchie citent les relations', () {
      expect(
        logic.hierarchyRules(hierarchy).any((r) => r.contains('EmbarqueSur')),
        isTrue,
      );
    });
  });

  group('jointure par restriction', () {
    final left = ConceptGraph(
      nodes: [concept('a', 'Avion', referent: 'F-AGRA')],
    );
    final right = ConceptGraph(
      nodes: [concept('b', 'Airbus A320', referent: 'F-AGRA')],
    );

    test('la jointure simple garde deux concepts', () {
      expect(graphs.join(left, right).nodes.length, 2);
    });

    test('la jointure par restriction garde le type le plus précis', () {
      final merged = graphs.join(left, right, restrict: true);
      expect(merged.nodes.length, 1);
      expect(merged.nodes.first.type, 'Airbus A320');
    });

    test('deux passagers génériques restent distincts', () {
      final left = ConceptGraph(
        nodes: [
          concept('p1', 'Passager', referent: '*'),
          concept('b', 'Billet', referent: '*'),
          relation('reserve', 'Réserve'),
        ],
        arcs: const [
          GraphArc(id: 'left1', from: 'reserve', to: 'p1', argument: 1),
          GraphArc(id: 'left2', from: 'reserve', to: 'b', argument: 2),
        ],
      );
      final right = ConceptGraph(
        nodes: [
          concept('p2', 'Passager', referent: '*'),
          concept('plane', 'Avion', referent: '*'),
          relation('transporte', 'Transporte'),
        ],
        arcs: const [
          GraphArc(id: 'right1', from: 'transporte', to: 'p2', argument: 1),
          GraphArc(id: 'right2', from: 'transporte', to: 'plane', argument: 2),
        ],
      );

      final merged = graphs.join(left, right);

      expect(
        merged.nodes
            .where((node) => node.kind == NodeKind.concept)
            .where((node) => node.type == 'Passager')
            .length,
        2,
      );
    });
  });

  group('déduction logique et projection', () {
    test('Q se déduit de K quand elle se projette', () {
      final k = _transport(planeType: 'Airbus A320', planeReferent: 'F-AGRA');
      final q = _transport();
      expect(graphs.project(q, k).exists, isTrue);
      expect(logic.entails(k, q, hierarchy).entailed, isTrue);
    });

    test('Q ne se déduit pas de K quand la relation manque', () {
      final k = ConceptGraph(
        nodes: [
          concept('p', 'Passager', referent: '*'),
          concept('b', 'Billet', referent: '*'),
          relation('r', 'Réserve'),
        ],
        arcs: const [
          GraphArc(id: 'a1', from: 'r', to: 'p', argument: 1),
          GraphArc(id: 'a2', from: 'r', to: 'b', argument: 2),
        ],
      );
      final q = _transport();
      expect(graphs.project(q, k).exists, isFalse);
      expect(logic.entails(k, q, hierarchy).entailed, isFalse);
    });

    test('la déduction utilise la hiérarchie des relations', () {
      final k = _transport(relationName: 'Embarque sur');
      expect(logic.entails(k, _transport(), hierarchy).entailed, isTrue);
    });
  });

  group('formule vers graphe', () {
    const types = ['Passager', 'Avion', 'Billet'];
    const relations = ['Transporte', 'Réserve'];

    test('aller-retour graphe → formule → graphe', () {
      final original = _transport();
      final formula = logic.translate(original).formula;
      final rebuilt = logic.graphFromFormula(
        formula,
        hierarchy,
        types,
        relations,
      );
      expect(rebuilt.nodes.length, original.nodes.length);
      expect(rebuilt.arcs.length, original.arcs.length);
      expect(logic.translate(rebuilt).formula, formula);
    });

    test('refuse un prédicat inconnu', () {
      expect(
        () =>
            logic.graphFromFormula('∃x (Chat(x))', hierarchy, types, relations),
        throwsArgumentError,
      );
    });
  });

  group('abduction complète', () {
    test('C s’explique par M ou par T', () {
      final result = reasoning.abductExplanations(
        'C',
        ReasoningEngine.aviationRules,
        <String>{},
      );
      expect(result, [
        <String>{'M'},
        <String>{'T'},
      ]);
    });

    test('un fait connu explique déjà l’observation', () {
      final result = reasoning.abductExplanations(
        'C',
        ReasoningEngine.aviationRules,
        {'M'},
      );
      expect(result, [<String>{}]);
    });

    test('une règle à deux prémisses demande les deux hypothèses', () {
      final result = reasoning.abductExplanations(
        'X',
        [
          const Rule({'A', 'B'}, 'X'),
        ],
        <String>{},
      );
      expect(result, [
        <String>{'A', 'B'},
      ]);
    });

    test('une règle conjointe ne devient pas une disjonction', () {
      final result = reasoning.abductExplanations(
        'R',
        [
          const Rule({'M', 'T'}, 'R'),
        ],
        <String>{},
      );
      expect(result, [
        <String>{'M', 'T'},
      ]);
    });
  });

  group('induction à partir d’observations', () {
    test('M → R est acceptée sans contre-exemple', () {
      final result = reasoning.induceRules(
        'R',
        [
          {'M', 'R'},
          {'M', 'T', 'R'},
        ],
        [
          {'C'},
        ],
        ['M', 'T', 'R', 'C'],
      );
      expect(
        result.where((c) => c.accepted).map((c) => c.rule.premises).toList(),
        [
          {'M'},
        ],
      );
    });

    test('un contre-exemple réfute la règle', () {
      final result = reasoning.induceRules(
        'R',
        [
          {'M', 'R'},
        ],
        [
          {'M'},
        ],
        ['M', 'T', 'R', 'C'],
      );
      expect(result.any((c) => c.accepted), isFalse);
      expect(
        result.firstWhere((c) => c.rule.premises.contains('M')).counterExamples,
        isNotEmpty,
      );
    });

    test('aucune observation positive n’invente pas une règle', () {
      final result = reasoning.induce(
        'M',
        'R',
        const [],
        [
          {'M'},
        ],
      );
      expect(result.rule, isNull);
      expect(result.counterExamples, isNotEmpty);
    });

    test('M sans R compte contre M → R', () {
      final result = reasoning.induce(
        'M',
        'R',
        [
          {'M', 'R'},
        ],
        [
          {'M'},
        ],
      );
      expect(result.rule, isNull);
      expect(result.counterExamples, [
        {'M'},
      ]);
    });
  });
}
