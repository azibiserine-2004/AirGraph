import 'package:airgraph_engine/airgraph_engine.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  const engine = LogicEngine();

  test('traduit les génériques avec quantificateur existentiel', () {
    final translation = engine.translate(transportGraph(planeReferent: '*'));
    expect(translation.formula, startsWith('∃'));
    expect(translation.formula, contains('Avion('));
    expect(translation.formula, contains('Transporte('));
  });

  test('traduit les individus en constantes sans les quantifier', () {
    final translation = engine.translate(
      transportGraph(planeReferent: 'F-AGRA'),
    );
    expect(translation.formula, contains('fagra'));
    expect(translation.formula, isNot(contains('∃fagra')));
  });

  test('produit les règles de hiérarchie', () {
    final rules = engine.hierarchyRules(TypeHierarchy.aviation);
    expect(rules, contains('∀x (AvionCommercial(x) → Avion(x))'));
  });
}
