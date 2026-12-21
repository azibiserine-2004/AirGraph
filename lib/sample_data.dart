import 'package:airgraph_engine/airgraph_engine.dart';

ConceptGraph reservationGraph({bool extended = false}) {
  final nodes = <GraphNode>[
    const GraphNode(
      id: 'passager',
      label: 'Passager',
      kind: NodeKind.concept,
      type: 'Passager',
      referent: '*',
      position: GraphPoint(110, 95),
    ),
    const GraphNode(
      id: 'billet',
      label: 'Billet',
      kind: NodeKind.concept,
      type: 'Billet',
      referent: '*',
      position: GraphPoint(505, 95),
    ),
    const GraphNode(
      id: 'reserve',
      label: 'Réserve',
      kind: NodeKind.relation,
      position: GraphPoint(305, 210),
    ),
  ];
  final arcs = <GraphArc>[
    const GraphArc(
      id: 'reserve-1',
      from: 'reserve',
      to: 'passager',
      argument: 1,
    ),
    const GraphArc(id: 'reserve-2', from: 'reserve', to: 'billet', argument: 2),
  ];
  if (extended) {
    nodes.addAll(const [
      GraphNode(
        id: 'compagnie',
        label: 'Air Algérie',
        kind: NodeKind.concept,
        type: 'Compagnie aérienne',
        referent: 'Air Algérie',
        position: GraphPoint(500, 330),
      ),
      GraphNode(
        id: 'emet',
        label: 'Émet',
        kind: NodeKind.relation,
        position: GraphPoint(305, 330),
      ),
    ]);
    arcs.addAll(const [
      GraphArc(id: 'emet-1', from: 'emet', to: 'compagnie', argument: 1),
      GraphArc(id: 'emet-2', from: 'emet', to: 'billet', argument: 2),
    ]);
  }
  return ConceptGraph(nodes: nodes, arcs: arcs);
}

ConceptGraph transportGraph() => const ConceptGraph(
      nodes: [
        GraphNode(
          id: 'alice',
          label: 'Alice',
          kind: NodeKind.concept,
          type: 'Passager',
          referent: 'Alice',
          position: GraphPoint(100, 95),
        ),
        GraphNode(
          id: 'a320',
          label: 'F-AGRA',
          kind: NodeKind.concept,
          type: 'Airbus A320',
          referent: 'F-AGRA',
          position: GraphPoint(500, 95),
        ),
        GraphNode(
          id: 'transporte',
          label: 'Transporte',
          kind: NodeKind.relation,
          position: GraphPoint(300, 220),
        ),
      ],
      arcs: [
        GraphArc(
            id: 'transporte-1', from: 'transporte', to: 'alice', argument: 1),
        GraphArc(
            id: 'transporte-2', from: 'transporte', to: 'a320', argument: 2),
      ],
    );

ConceptGraph delayedFlightGraph() => const ConceptGraph(
      nodes: [
        GraphNode(
          id: 'vol',
          label: 'AH1001',
          kind: NodeKind.concept,
          type: 'Vol',
          referent: 'AH1001',
          position: GraphPoint(120, 100),
        ),
        GraphNode(
          id: 'retard',
          label: 'Subit',
          kind: NodeKind.relation,
          position: GraphPoint(310, 210),
        ),
        GraphNode(
          id: 'evenement',
          label: 'Retard',
          kind: NodeKind.concept,
          type: 'Événement',
          referent: 'R1',
          position: GraphPoint(500, 100),
        ),
      ],
      arcs: [
        GraphArc(id: 'subit-1', from: 'retard', to: 'vol', argument: 1),
        GraphArc(id: 'subit-2', from: 'retard', to: 'evenement', argument: 2),
      ],
    );
