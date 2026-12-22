import 'package:airgraph/domain.dart';
import 'package:airgraph_engine/airgraph_engine.dart';
import 'package:flutter_test/flutter_test.dart';

GraphNode c(String id, String type) => GraphNode(
      id: id,
      label: type,
      kind: NodeKind.concept,
      type: type,
      referent: '*',
      position: const GraphPoint(0, 0),
    );
GraphNode r(String id, String label) => GraphNode(
      id: id,
      label: label,
      kind: NodeKind.relation,
      position: const GraphPoint(0, 0),
    );
GraphArc a(String id, String from, String to, int n) =>
    GraphArc(id: id, from: from, to: to, argument: n);

List<String> check(List<GraphNode> nodes, List<GraphArc> arcs) =>
    AviationDomain.validate(
      ConceptGraph(nodes: nodes, arcs: arcs),
      requireConnected: true,
    );

void main() {
  test('CORRECT : Passager -1-> Réserve -2-> Billet', () {
    expect(
      check([c('p', 'Passager'), c('b', 'Billet'), r('r', 'Réserve')],
          [a('1', 'r', 'p', 1), a('2', 'r', 'b', 2)]),
      isEmpty,
    );
  });
  test('CORRECT : un concept seul', () {
    expect(check([c('p', 'Passager')], []), isEmpty);
  });
  test('FAUX : deux concepts sans relation', () {
    final p = check([c('p', 'Passager'), c('v', 'Vol')], []);
    expect(p.length, 2);
    expect(p.first, contains('aucune relation'));
  });
  test('FAUX : relation sans arc', () {
    final p = check([c('p', 'Passager'), c('b', 'Billet'), r('r', 'Réserve')], []);
    expect(p.any((e) => e.contains('aucun arc')), isTrue);
  });
  test('FAUX : arc numéro 2 manquant', () {
    final p = check([c('p', 'Passager'), c('b', 'Billet'), r('r', 'Réserve')],
        [a('1', 'r', 'p', 1)]);
    expect(p.any((e) => e.contains('arc numéro 2')), isTrue);
  });
  test('FAUX : mauvais type (Vol au lieu de Billet)', () {
    final p = check([c('p', 'Passager'), c('v', 'Vol'), r('r', 'Réserve')],
        [a('1', 'r', 'p', 1), a('2', 'r', 'v', 2)]);
    expect(p, isNotEmpty);
  });
  test('FAUX : deux arcs avec le même numéro', () {
    final p = check([c('p', 'Passager'), c('b', 'Billet'), r('r', 'Réserve')],
        [a('1', 'r', 'p', 1), a('2', 'r', 'b', 1)]);
    expect(p.any((e) => e.contains('même numéro')), isTrue);
  });
  test('FAUX : arc entre deux concepts', () {
    final p = check([c('p', 'Passager'), c('b', 'Billet')],
        [a('1', 'p', 'b', 1)]);
    expect(p.any((e) => e.contains('doit partir d’une relation')), isTrue);
  });
  test('FAUX : deux morceaux non reliés', () {
    final p = check([
      c('p', 'Passager'), c('b', 'Billet'), r('r', 'Réserve'),
      c('v', 'Avion'), c('x', 'Aéroport'), r('t', 'Atterrit à'),
    ], [
      a('1', 'r', 'p', 1), a('2', 'r', 'b', 2),
      a('3', 't', 'v', 1), a('4', 't', 'x', 2),
    ]);
    expect(p.any((e) => e.contains('plusieurs morceaux')), isTrue);
  });
  test('Projection : sans requireConnected, faits séparés acceptés', () {
    final g = ConceptGraph(nodes: [c('p', 'Passager'), c('v', 'Vol')]);
    expect(AviationDomain.validate(g), isEmpty);
  });
}
