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
}
