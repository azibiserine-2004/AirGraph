import 'package:airgraph_engine/airgraph_engine.dart';
import 'package:airgraph/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('valide une relation avec les bons types', () {
    final graph = ConceptGraph(
      nodes: [
        GraphNode(
          id: 'p',
          label: 'Alice',
          kind: NodeKind.concept,
          type: 'Passager',
          referent: 'Alice',
          position: const GraphPoint(60, 60),
        ),
        GraphNode(
          id: 'b',
          label: 'B1',
          kind: NodeKind.concept,
          type: 'Billet',
          referent: 'B1',
          position: const GraphPoint(260, 60),
        ),
        GraphNode(
          id: 'r',
          label: 'Réserve',
          kind: NodeKind.relation,
          position: const GraphPoint(160, 160),
        ),
      ],
      arcs: const [
        GraphArc(id: 'a1', from: 'r', to: 'p', argument: 1),
        GraphArc(id: 'a2', from: 'r', to: 'b', argument: 2),
      ],
    );

    expect(AviationDomain.validate(graph), isEmpty);
  });

  test('refuse un type ou une relation hors du domaine', () {
    final graph = ConceptGraph(nodes: [
      GraphNode(
        id: 'x',
        label: 'Chat',
        kind: NodeKind.concept,
        type: 'Chat',
        referent: '*',
        position: const GraphPoint(60, 60),
      ),
    ]);

    expect(AviationDomain.validate(graph), isNotEmpty);
  });

  test('refuse une relation avec un argument manquant', () {
    final graph = ConceptGraph(nodes: [
      GraphNode(
        id: 'p',
        label: 'Passager',
        kind: NodeKind.concept,
        type: 'Passager',
        referent: '*',
        position: const GraphPoint(60, 60),
      ),
      GraphNode(
        id: 'r',
        label: 'Réserve',
        kind: NodeKind.relation,
        position: const GraphPoint(160, 160),
      ),
    ], arcs: const [
      GraphArc(id: 'a1', from: 'r', to: 'p', argument: 1),
    ]);

    expect(AviationDomain.validate(graph), isNotEmpty);
  });
}
