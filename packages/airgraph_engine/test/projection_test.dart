import 'package:airgraph_engine/airgraph_engine.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  const engine = GraphEngine();

  test('refuse un graphe vide', () {
    final result = engine.project(const ConceptGraph(), transportGraph());
    expect(result.exists, isFalse);
    expect(result.explanation, contains('vide'));
  });

  test('projette un type recherché sur un sous-type disponible', () {
    final query = transportGraph(planeType: 'Avion');
    final knowledge = transportGraph(planeType: 'Airbus A320');
    final result = engine.project(query, knowledge);

    expect(result.exists, isTrue);
    expect(result.nodeMapping.length, 3);
    expect(result.arcMapping.length, 2);
  });

  test('impose le même individu lorsque le référent est précisé', () {
    final query = transportGraph(planeReferent: 'F-AGRA');
    final knowledge = transportGraph(planeReferent: 'F-TEST');
    final result = engine.project(query, knowledge);

    expect(result.exists, isFalse);
    expect(result.explanation, contains('Avion'));
  });

  test('le référent générique accepte un individu', () {
    final query = transportGraph(planeReferent: '*');
    final knowledge = transportGraph(planeReferent: 'F-AGRA');
    expect(engine.project(query, knowledge).exists, isTrue);
  });

  test('préserve le nom des relations', () {
    final result = engine.project(
      transportGraph(),
      transportGraph(relationName: 'Pilote'),
    );
    expect(result.exists, isFalse);
  });

  test('préserve strictement l’ordre des arguments', () {
    final result = engine.project(
      transportGraph(),
      transportGraph(swapArguments: true),
    );
    expect(result.exists, isFalse);
    expect(result.explanation, contains('ordre'));
  });

  test('explique une relation absente des connaissances', () {
    final result = engine.project(
      transportGraph(),
      transportGraph(relationName: 'Pilote'),
    );
    expect(result.exists, isFalse);
    expect(result.explanation, contains('relation'));
    expect(result.explanation, contains('Transporte'));
  });

  test('explique un type absent des connaissances', () {
    final result = engine.project(
      transportGraph(planeType: 'Avion cargo'),
      transportGraph(planeType: 'Avion commercial'),
    );
    expect(result.exists, isFalse);
    expect(result.explanation, contains('Avion cargo'));
  });

  test('explique un référent différent', () {
    final result = engine.project(
      transportGraph(planeReferent: 'F-AGRA'),
      transportGraph(planeReferent: 'F-TEST'),
    );
    expect(result.explanation, contains('F-AGRA'));
    expect(result.explanation, contains('F-TEST'));
  });

  test('explique l’absence de lien entre deux concepts existants', () {
    final knowledge = ConceptGraph(
      nodes: [
        concept('p', 'Passager', referent: 'Alice'),
        concept('boeing', 'Boeing 737', referent: 'F-B1'),
        concept('airbus', 'Airbus A320', referent: 'F-AGRA'),
        relation('r', 'Transporte'),
      ],
      arcs: const [
        GraphArc(id: 'a1', from: 'r', to: 'p', argument: 1),
        GraphArc(id: 'a2', from: 'r', to: 'boeing', argument: 2),
      ],
    );
    final query = transportGraph(
      planeType: 'Airbus A320',
      planeReferent: 'F-AGRA',
    );
    final result = engine.project(query, knowledge);
    expect(result.exists, isFalse);
    expect(result.explanation, contains('Aucun lien'));
  });

  test('garde un journal des essais en cas de succès', () {
    final result = engine.project(transportGraph(), transportGraph());
    expect(result.exists, isTrue);
    expect(result.trace, isNotEmpty);
    expect(result.trace.any((line) => line.contains('Essai')), isTrue);
    expect(result.trace.any((line) => line.contains('projection n°1')), isTrue);
  });

  test('garde un journal des essais en cas d’échec', () {
    final result = engine.project(
      transportGraph(planeReferent: 'F-AGRA'),
      transportGraph(planeReferent: 'F-TEST'),
    );
    expect(result.exists, isFalse);
    expect(result.trace, isNotEmpty);
    expect(result.trace.any((line) => line.contains('Aucun candidat')), isTrue);
  });

  test('trouve toutes les projections possibles', () {
    final knowledge = ConceptGraph(
      nodes: [
        concept('p', 'Passager', referent: 'Alice'),
        concept('a1', 'Airbus A320', referent: 'F-1'),
        concept('a2', 'Boeing 737', referent: 'F-2'),
        relation('r1', 'Transporte'),
        relation('r2', 'Transporte'),
      ],
      arcs: const [
        GraphArc(id: 'x1', from: 'r1', to: 'p', argument: 1),
        GraphArc(id: 'x2', from: 'r1', to: 'a1', argument: 2),
        GraphArc(id: 'x3', from: 'r2', to: 'p', argument: 1),
        GraphArc(id: 'x4', from: 'r2', to: 'a2', argument: 2),
      ],
    );
    final result = engine.project(transportGraph(), knowledge);
    expect(result.exists, isTrue);
    expect(result.solutions.length, 2);
    final planes = result.solutions
        .map((solution) => solution.nodeMapping['plane'])
        .toSet();
    expect(planes, {'a1', 'a2'});
    expect(result.nodeMapping, result.solutions.first.nodeMapping);
  });

  test('refuse une relation de même nom avec un autre nombre d’arguments', () {
    final query = ConceptGraph(
      nodes: [
        concept('p', 'Passager', referent: 'Alice'),
        relation('r', 'Transporte'),
      ],
      arcs: const [GraphArc(id: 'a1', from: 'r', to: 'p', argument: 1)],
    );
    final result = engine.project(query, transportGraph());
    expect(result.exists, isFalse);
    expect(result.explanation, contains('arguments'));
  });
}
