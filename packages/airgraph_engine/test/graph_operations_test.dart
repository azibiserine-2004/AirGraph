import 'package:airgraph_engine/airgraph_engine.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  const engine = GraphEngine();

  test('généralise un type et un individu', () {
    final graph = transportGraph(
      planeType: 'Airbus A320',
      planeReferent: 'F-AGRA',
    );
    final byType = engine.generalizeType(graph, 'plane', 'Avion commercial');
    final generic = engine.generalizeReferent(byType, 'plane');

    expect(generic.node('plane').type, 'Avion commercial');
    expect(generic.node('plane').referent, '*');
  });

  test('refuse une fausse généralisation', () {
    expect(
      () => engine.generalizeType(
        transportGraph(planeType: 'Avion'),
        'plane',
        'Airbus A320',
      ),
      throwsArgumentError,
    );
  });

  test('spécialise un type vers un sous-type', () {
    final specialized = engine.specializeType(
      transportGraph(planeType: 'Avion'),
      'plane',
      'Avion cargo',
    );
    expect(specialized.node('plane').type, 'Avion cargo');
  });

  test('joint deux graphes sur des concepts identiques', () {
    final left = transportGraph(planeReferent: 'F-AGRA');
    final right = ConceptGraph(
      nodes: [
        concept('samePlane', 'Avion', referent: 'F-AGRA'),
        concept('airport', 'Aéroport', referent: 'ALG'),
        relation('lands', 'Atterrit à'),
      ],
      arcs: const [
        GraphArc(id: 'lands1', from: 'lands', to: 'samePlane', argument: 1),
        GraphArc(id: 'lands2', from: 'lands', to: 'airport', argument: 2),
      ],
    );
    final joined = engine.join(left, right);

    expect(joined.nodes.where((node) => node.type == 'Avion').length, 1);
    expect(
      joined.arcs.any((arc) => arc.from == 'lands' && arc.to == 'plane'),
      isTrue,
    );
  });

  test('simplifie les relations en double avec mêmes arguments', () {
    final graph = ConceptGraph(
      nodes: [
        concept('p', 'Passager', referent: 'Alice'),
        concept('b', 'Bagage', referent: 'B1'),
        relation('r1', 'Transporte'),
        relation('r2', 'Transporte'),
      ],
      arcs: const [
        GraphArc(id: 'a1', from: 'r1', to: 'p', argument: 1),
        GraphArc(id: 'a2', from: 'r1', to: 'b', argument: 2),
        GraphArc(id: 'a3', from: 'r2', to: 'p', argument: 1),
        GraphArc(id: 'a4', from: 'r2', to: 'b', argument: 2),
      ],
    );
    final simplified = engine.simplifyDuplicates(graph);

    expect(
      simplified.nodes.where((node) => node.kind == NodeKind.relation).length,
      1,
    );
    expect(simplified.arcs.length, 2);
  });

  test('sérialise et restaure sans perte', () {
    final original = transportGraph(planeReferent: 'F-AGRA');
    final restored = ConceptGraph.decode(original.encode());
    expect(restored.nodes.length, original.nodes.length);
    expect(restored.arcs.length, original.arcs.length);
    expect(restored.node('plane').referent, 'F-AGRA');
  });
}
