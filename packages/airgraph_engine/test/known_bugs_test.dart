import 'package:airgraph_engine/airgraph_engine.dart';
import 'package:test/test.dart';

void main() {
  const graphs = GraphEngine();
  const logic = LogicEngine();
  const reasoning = ReasoningEngine();

  test('les passagers génériques ne sont pas fusionnés', () {
    final left = ConceptGraph(nodes: [
      GraphNode(
        id: 'p1',
        label: 'Passager',
        kind: NodeKind.concept,
        type: 'Passager',
        referent: '*',
        position: const GraphPoint(60, 60),
      ),
    ]);
    final right = ConceptGraph(nodes: [
      GraphNode(
        id: 'p2',
        label: 'Passager',
        kind: NodeKind.concept,
        type: 'Passager',
        referent: '*',
        position: const GraphPoint(260, 60),
      ),
    ]);
    final joined = graphs.join(left, right);
    expect(joined.nodes.length, 2);
  });

  test('les individus nommés sont fusionnés', () {
    final left = ConceptGraph(nodes: [
      GraphNode(
        id: 'p1',
        label: 'Alice',
        kind: NodeKind.concept,
        type: 'Passager',
        referent: 'Alice',
        position: const GraphPoint(60, 60),
      ),
    ]);
    final right = ConceptGraph(nodes: [
      GraphNode(
        id: 'p2',
        label: 'Alice',
        kind: NodeKind.concept,
        type: 'Passager',
        referent: 'Alice',
        position: const GraphPoint(260, 60),
      ),
    ]);
    expect(graphs.join(left, right).nodes.length, 1);
  });

  test('l induction refuse les observations positives inexistantes', () {
    expect(
      reasoning.induce('M', 'R', const [], const [
        {'M'},
      ]).rule,
      isNull,
    );
  });

  test('M sans R est un contre-exemple', () {
    final result = reasoning.induce(
      'M',
      'R',
      const [
        {'M', 'R'},
      ],
      const [
        {'M'},
      ],
    );
    expect(result.rule, isNull);
    expect(result.counterExamples, isNotEmpty);
  });

  test('une règle à deux prémisses reste une conjonction', () {
    expect(
      reasoning.abductExplanations(
        'R',
        const [
          Rule({'M', 'T'}, 'R')
        ],
        const <String>{},
      ),
      [
        {'M', 'T'},
      ],
    );
  });

  test('F-AGRA reste distinct de FAGRA', () {
    final hyphen = ConceptGraph(nodes: [
      GraphNode(
        id: 'a',
        label: 'F-AGRA',
        kind: NodeKind.concept,
        type: 'Avion',
        referent: 'F-AGRA',
        position: const GraphPoint(60, 60),
      ),
    ]);
    final plain = ConceptGraph(nodes: [
      GraphNode(
        id: 'a',
        label: 'FAGRA',
        kind: NodeKind.concept,
        type: 'Avion',
        referent: 'FAGRA',
        position: const GraphPoint(60, 60),
      ),
    ]);
    expect(
      logic.translate(hyphen).formula,
      isNot(logic.translate(plain).formula),
    );
  });

  test('Noël est normalisé en noel', () {
    final graph = ConceptGraph(nodes: [
      GraphNode(
        id: 'a',
        label: 'Noël',
        kind: NodeKind.concept,
        type: 'Aéroport',
        referent: 'Noël',
        position: const GraphPoint(60, 60),
      ),
    ]);
    expect(logic.translate(graph).formula, contains('noel'));
  });

  test('une relation sans argument est rejetée', () {
    final graph = ConceptGraph(nodes: [
      GraphNode(
        id: 'r',
        label: 'Réserve',
        kind: NodeKind.relation,
        position: const GraphPoint(160, 160),
      ),
    ]);
    expect(graphs.validate(graph), contains(contains('aucun argument')));
  });
}
