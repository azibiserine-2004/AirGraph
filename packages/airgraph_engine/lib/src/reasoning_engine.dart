class Rule {
  const Rule(this.premises, this.conclusion);
  final Set<String> premises;
  final String conclusion;

  @override
  String toString() => '${premises.join(' ∧ ')} → $conclusion';
}

class DeductionResult {
  const DeductionResult(this.facts, this.steps);
  final Set<String> facts;
  final List<String> steps;
}

class ResolutionResult {
  const ResolutionResult({required this.proved, required this.steps});
  final bool proved;
  final List<String> steps;
}

class InductionResult {
  const InductionResult({required this.rule, required this.counterExamples});
  final Rule? rule;
  final List<Set<String>> counterExamples;
}

/// Un candidat de règle induite et la raison de son acceptation ou de son rejet.
class InductionCandidate {
  const InductionCandidate({
    required this.rule,
    required this.accepted,
    required this.uncovered,
    required this.counterExamples,
  });
  final Rule rule;
  final bool accepted;

  /// Observations positives qui ne contiennent pas toutes les prémisses.
  final List<Set<String>> uncovered;

  /// Observations négatives qui contiennent toutes les prémisses.
  final List<Set<String>> counterExamples;
}

class ReasoningEngine {
  const ReasoningEngine();

  static const aviationRules = [
    Rule({'M'}, 'R'),
    Rule({'T'}, 'R'),
    Rule({'R'}, 'C'),
  ];

  DeductionResult forwardChain(Set<String> initial, List<Rule> rules) {
    final facts = {...initial};
    final steps = <String>[];
    var changed = true;
    while (changed) {
      changed = false;
      for (final rule in rules) {
        if (facts.containsAll(rule.premises) && facts.add(rule.conclusion)) {
          steps.add(
            '${rule.premises.join(', ')} vrais ; modus ponens sur $rule ; donc ${rule.conclusion}.',
          );
          changed = true;
        }
      }
    }
    return DeductionResult(facts, steps);
  }

  ResolutionResult proveByRefutation(
    Set<String> facts,
    List<Rule> rules,
    String goal,
  ) {
    final clauses = <Set<String>>[
      for (final fact in facts) {fact},
      for (final rule in rules)
        {for (final premise in rule.premises) '¬$premise', rule.conclusion},
      {'¬$goal'},
    ];
    final steps = <String>[
      'Ajout de la négation du but : ¬$goal.',
      for (final clause in clauses) 'Clause : ${_formatClause(clause)}.',
    ];
    final known = <String>{for (final clause in clauses) _key(clause)};
    var changed = true;
    while (changed) {
      changed = false;
      final snapshot = [...clauses];
      for (var i = 0; i < snapshot.length; i++) {
        for (var j = i + 1; j < snapshot.length; j++) {
          for (final literal in snapshot[i]) {
            final opposite =
                literal.startsWith('¬') ? literal.substring(1) : '¬$literal';
            if (!snapshot[j].contains(opposite)) continue;
            final resolvent = <String>{
              ...snapshot[i].where((item) => item != literal),
              ...snapshot[j].where((item) => item != opposite),
            };
            final tautology = resolvent.any(
              (item) => resolvent.contains(
                item.startsWith('¬') ? item.substring(1) : '¬$item',
              ),
            );
            if (tautology) continue;
            if (resolvent.isNotEmpty && !known.add(_key(resolvent))) continue;
            steps.add(
              'Résolution de ${_formatClause(snapshot[i])} et '
              '${_formatClause(snapshot[j])} sur ${literal.replaceFirst('¬', '')} '
              '→ ${_formatClause(resolvent)}.',
            );
            if (resolvent.isEmpty) {
              steps.add('La clause vide □ est obtenue : $goal est prouvé.');
              return ResolutionResult(proved: true, steps: steps);
            }
            clauses.add(resolvent);
            changed = true;
          }
        }
      }
    }
    steps.add('Saturation sans clause vide : la preuve échoue.');
    return ResolutionResult(proved: false, steps: steps);
  }

  String _key(Set<String> clause) => (clause.toList()..sort()).join('|');

  String _formatClause(Set<String> clause) =>
      clause.isEmpty ? '□' : (clause.toList()..sort()).join(' ∨ ');

  List<String> abduct(
    Set<String> observations,
    List<Rule> rules,
    Set<String> known,
  ) {
    final explanations = <String>{};
    void explain(String goal, Set<String> visiting) {
      if (known.contains(goal) || visiting.contains(goal)) return;
      final causes = rules.where((rule) => rule.conclusion == goal).toList();
      if (causes.isEmpty) {
        explanations.add(goal);
        return;
      }
      for (final rule in causes) {
        for (final premise in rule.premises) {
          explain(premise, {...visiting, goal});
        }
      }
    }

    for (final observation in observations) {
      explain(observation, {});
    }
    return explanations.toList()..sort();
  }

  InductionResult induce(
    String candidatePremise,
    String conclusion,
    List<Set<String>> positive,
    List<Set<String>> negative,
  ) {
    final counterExamples = negative
        .where(
          (observation) =>
              observation.contains(candidatePremise) &&
              !observation.contains(conclusion),
        )
        .toList();
    final coversAll = positive.every(
      (observation) =>
          observation.contains(candidatePremise) &&
          observation.contains(conclusion),
    );
    return InductionResult(
      rule: positive.isNotEmpty && coversAll && counterExamples.isEmpty
          ? Rule({candidatePremise}, conclusion)
          : null,
      counterExamples: counterExamples,
    );
  }

  /// Abduction complète : renvoie les ensembles minimaux d'hypothèses qui,
  /// avec les règles et les faits [known], expliquent [observation].
  /// Un ensemble vide signifie que l'observation est déjà expliquée.
  List<Set<String>> abductExplanations(
    String observation,
    List<Rule> rules,
    Set<String> known,
  ) {
    List<Set<String>> explain(String goal, Set<String> visiting) {
      if (known.contains(goal)) return [<String>{}];
      if (visiting.contains(goal)) return const [];
      final causes = rules.where((rule) => rule.conclusion == goal).toList();
      if (causes.isEmpty) {
        return [
          <String>{goal}
        ];
      }
      final result = <Set<String>>[];
      for (final rule in causes) {
        var combos = <Set<String>>[<String>{}];
        for (final premise in rule.premises) {
          final options = explain(premise, {...visiting, goal});
          combos = [
            for (final base in combos)
              for (final option in options) {...base, ...option},
          ];
          if (combos.isEmpty) break;
        }
        result.addAll(combos);
      }
      return result;
    }

    final all = explain(observation, {});
    final unique = <String, Set<String>>{
      for (final set in all) (set.toList()..sort()).join('|'): set,
    }.values.toList();
    final minimal = unique
        .where(
          (set) => !unique.any(
            (other) => other.length < set.length && set.containsAll(other),
          ),
        )
        .toList()
      ..sort((a, b) {
        final byLength = a.length.compareTo(b.length);
        return byLength != 0
            ? byLength
            : (a.toList()..sort())
                .join()
                .compareTo((b.toList()..sort()).join());
      });
    return minimal;
  }

  /// Induction : cherche les règles `prémisses → conclusion` cohérentes avec
  /// les observations. Essaie d'abord chaque prémisse seule, puis les paires
  /// si aucune règle simple n'est acceptée.
  List<InductionCandidate> induceRules(
    String conclusion,
    List<Set<String>> positive,
    List<Set<String>> negative,
    Iterable<String> propositions,
  ) {
    final props = propositions.where((p) => p != conclusion).toList()..sort();
    InductionCandidate check(Set<String> premises) {
      final uncovered = positive
          .where(
            (obs) => !obs.contains(conclusion) || !obs.containsAll(premises),
          )
          .toList();
      final counters = negative
          .where(
            (obs) => obs.containsAll(premises) && !obs.contains(conclusion),
          )
          .toList();
      return InductionCandidate(
        rule: Rule(premises, conclusion),
        accepted: positive.isNotEmpty && uncovered.isEmpty && counters.isEmpty,
        uncovered: uncovered,
        counterExamples: counters,
      );
    }

    final result = [
      for (final p in props) check({p})
    ];
    if (!result.any((c) => c.accepted)) {
      for (var i = 0; i < props.length; i++) {
        for (var j = i + 1; j < props.length; j++) {
          final candidate = check({props[i], props[j]});
          if (candidate.accepted) result.add(candidate);
        }
      }
    }
    return result;
  }
}
