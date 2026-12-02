import 'package:airgraph_engine/airgraph_engine.dart';
import 'package:test/test.dart';

void main() {
  const engine = ReasoningEngine();
  const rules = ReasoningEngine.aviationRules;

  test('déduit R puis C par modus ponens', () {
    final result = engine.forwardChain({'M'}, rules);
    expect(result.facts, containsAll({'M', 'R', 'C'}));
    expect(result.steps.length, 2);
  });

  test('prouve C par résolution et clause vide', () {
    final result = engine.proveByRefutation({'T'}, rules, 'C');
    expect(result.proved, isTrue);
    expect(result.steps.last, contains('□'));
  });

  test('l’abduction propose les causes possibles de R', () {
    expect(engine.abduct({'R'}, rules, {}).toSet(), {'M', 'T'});
  });

  test('l’abduction remonte aux causes racines de C', () {
    expect(engine.abduct({'C'}, rules, {}).toSet(), {'M', 'T'});
  });

  test('induit une règle si aucun contre-exemple ne la réfute', () {
    final result = engine.induce(
      'M',
      'R',
      [
        {'M', 'R'},
        {'M', 'R', 'C'},
      ],
      [
        {'T', 'R'},
      ],
    );
    expect(result.rule?.conclusion, 'R');
    expect(result.counterExamples, isEmpty);
  });

  test('signale les contre-exemples à une induction', () {
    final result = engine.induce(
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
    expect(result.counterExamples, hasLength(1));
  });
}
