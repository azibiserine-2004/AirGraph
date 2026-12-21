import 'package:flutter/material.dart';

import '../app_theme.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

import '../domain.dart';
import '../knowledge_store.dart';
import '../widgets/common.dart';

/// Un cas observé pour l'induction : circonstances et résultat observé ou non.
class _Case {
  const _Case(this.props, this.positive);
  final Set<String> props;
  final bool positive;
}

class ReasoningScreen extends StatefulWidget {
  const ReasoningScreen({super.key});

  @override
  State<ReasoningScreen> createState() => _ReasoningScreenState();
}

class _ReasoningScreenState extends State<ReasoningScreen> {
  static const engine = ReasoningEngine();

  // La base est partagée avec l'écran « Projection » (voir SharedKnowledge).
  Set<String> get facts => SharedKnowledge.facts;
  List<Rule> get rules => SharedKnowledge.rules;
  Map<String, String> get labels => SharedKnowledge.labels;

  var mode = 0;
  var observation = 'R';
  var goal = 'C';
  var conclusion = 'R';
  String resultTitle = '';
  String resultSummary = '';
  List<String> steps = const [];
  bool success = true;
  // Ce que la base peut apprendre après un calcul.
  Set<String> pendingLearn = <String>{};
  List<Set<String>> explanationOptions = const [];
  List<Rule> inducedRules = const [];
  String note = '';

  // Cas observés pour l'induction.
  final cases = <_Case>[
    const _Case({'M'}, true),
    const _Case({'M', 'T'}, true),
    const _Case({'C'}, false),
  ];
  final newCase = <String>{};
  var newCaseResult = true;

  // Règle et proposition en cours de saisie.
  final newPremises = <String>{};
  var newConclusion = 'R';
  final codeController = TextEditingController();
  final labelController = TextEditingController();

  @override
  void initState() {
    super.initState();
    KnowledgeStore.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    codeController.dispose();
    labelController.dispose();
    super.dispose();
  }

  String _name(String p) => '$p (${labels[p] ?? p})';
  String _fmt(Set<String> s) => '{${(s.toList()..sort()).join(', ')}}';

  void _clearResult() {
    resultTitle = '';
    pendingLearn = <String>{};
    explanationOptions = const [];
    inducedRules = const [];
  }

  void _saved(String message) {
    note = message;
    KnowledgeStore.save();
  }

  // ---------- Calculs ----------

  void _run() {
    note = '';
    pendingLearn = <String>{};
    explanationOptions = const [];
    inducedRules = const [];
    switch (mode) {
      case 0:
        final result = engine.forwardChain(facts, rules);
        setState(() {
          success = true;
          resultTitle = 'Clôture déductive calculée';
          resultSummary =
              'Faits obtenus : ${(result.facts.toList()..sort()).map(_name).join(', ')}.';
          steps = result.steps.isEmpty
              ? ['Aucune règle ne s’applique aux faits connus.']
              : result.steps;
          pendingLearn = {...result.facts}.difference(facts);
        });
        break;
      case 1:
        final result = engine.proveByRefutation(facts, rules, goal);
        setState(() {
          success = result.proved;
          resultTitle = result.proved
              ? '$goal est prouvé par réfutation'
              : 'Preuve impossible';
          resultSummary = result.proved
              ? 'La négation ¬$goal conduit à la clause vide.'
              : 'Les faits et les règles ne permettent pas d’obtenir $goal.';
          steps = result.steps;
          pendingLearn = result.proved && !facts.contains(goal)
              ? <String>{goal}
              : <String>{};
        });
        break;
      case 2:
        final options = engine.abductExplanations(observation, rules, facts);
        setState(() {
          if (options.any((set) => set.isEmpty)) {
            success = true;
            resultTitle = 'Déjà expliquée';
            resultSummary =
                '${_name(observation)} est déjà une conséquence des faits connus et des règles.';
            steps = [
              'Observation : ${_name(observation)}.',
              'Avec les faits connus, la déduction obtient déjà $observation : aucune hypothèse à ajouter.',
            ];
          } else if (options.isEmpty) {
            success = false;
            resultTitle = 'Aucune explication';
            resultSummary =
                'Aucune règle ne permet d’expliquer ${_name(observation)}.';
            steps = ['Observation : ${_name(observation)}.'];
          } else {
            success = true;
            resultTitle = 'Hypothèses explicatives';
            resultSummary =
                'Explications minimales : ${options.map(_fmt).join(' ou ')}.';
            steps = [
              'Observation : ${_name(observation)}.',
              for (final option in options)
                'Hypothèse ${_fmt(option)} : avec les règles, $observation '
                    '${engine.forwardChain({
                              ...facts,
                              ...option
                            }, rules).facts.contains(observation) ? 'est bien déduit ✔' : 'n’est pas déduit ✘'}. '
                    'C’est une hypothèse, pas une preuve.',
            ];
            explanationOptions = options;
          }
        });
        break;
      default:
        final positives = [
          for (final c in cases.where((c) => c.positive))
            {...c.props, conclusion},
        ];
        final negatives = [
          for (final c in cases.where((c) => !c.positive)) c.props
        ];
        final candidates = engine.induceRules(
          conclusion,
          positives,
          negatives,
          labels.keys,
        );
        final accepted = candidates.where((c) => c.accepted).toList();
        setState(() {
          success = accepted.isNotEmpty;
          if (positives.isEmpty) {
            resultTitle = 'Observations insuffisantes';
            resultSummary =
                'Ajoutez au moins un cas où ${_name(conclusion)} est observé.';
            steps = const [];
          } else {
            resultTitle =
                accepted.isEmpty ? 'Aucune règle retenue' : 'Règles induites';
            resultSummary = accepted.isEmpty
                ? 'Chaque règle candidate est réfutée par un contre-exemple ou ne couvre pas tous les cas.'
                : accepted.map((c) => c.rule.toString()).join(' ; ');
            steps = [
              'Observations positives (${_name(conclusion)} observé) : ${positives.map(_fmt).join(', ')}.',
              'Observations négatives : ${negatives.isEmpty ? 'aucune' : negatives.map(_fmt).join(', ')}.',
              for (final c in candidates)
                if (c.accepted)
                  '${c.rule} : acceptée, elle couvre tous les cas positifs et aucun contre-exemple ne la contredit.'
                else if (c.counterExamples.isNotEmpty)
                  '${c.rule} : rejetée, contre-exemple ${_fmt(c.counterExamples.first)}.'
                else
                  '${c.rule} : rejetée, elle ne couvre pas ${_fmt(c.uncovered.first)}.',
              'L’induction généralise : une règle acceptée reste une hypothèse, un futur contre-exemple peut la réfuter.',
            ];
            inducedRules = [for (final c in accepted) c.rule];
          }
        });
    }
  }

  // ---------- Apprentissage ----------

  void _learn() => setState(() {
        final added = pendingLearn.toList()..sort();
        facts.addAll(pendingLearn);
        for (final p in added) {
          SharedKnowledge.recordEvent(p);
        }
        pendingLearn = <String>{};
        _saved(
          'La base a appris : ${added.map(_name).join(', ')}. '
          'Faits connus : ${(facts.toList()..sort()).join(', ')}. '
          'Ces événements sont aussi inscrits dans le graphe de connaissances (écran Projection).',
        );
      });

  void _assume(Set<String> option) => setState(() {
        facts.addAll(option);
        for (final p in option) {
          SharedKnowledge.recordEvent(p);
        }
        _clearResult();
        _saved('Hypothèse ${_fmt(option)} retenue comme faits connus.');
      });

  bool _addRule(Rule rule) {
    var added = false;
    setState(() {
      final exists = rules.any(
        (r) =>
            r.conclusion == rule.conclusion &&
            r.premises.length == rule.premises.length &&
            r.premises.containsAll(rule.premises),
      );
      if (exists) {
        note = 'La règle $rule existe déjà.';
        return;
      }
      rules.add(rule);
      _saved('Règle ajoutée à la base : $rule.');
      added = true;
    });
    return added;
  }

  void _readGraph() => setState(() {
        final found = SharedKnowledge.factsFromGraph();
        final added = found.difference(facts);
        facts.addAll(found);
        _clearResult();
        _saved(
          found.isEmpty
              ? 'Aucun événement reconnu dans le graphe de connaissances. Dans Projection, ajoutez par exemple [Événement : Retard] relié à un Vol par « Subit ».'
              : added.isEmpty
                  ? 'Les événements du graphe sont déjà connus : ${found.map(_name).join(', ')}.'
                  : 'Faits lus dans le graphe de connaissances : ${added.map(_name).join(', ')}.',
        );
      });

  void _addProposition() {
    final code = codeController.text.trim().toUpperCase();
    final label = labelController.text.trim();
    final valid = RegExp(r'^[A-Z][A-Z0-9]{0,2}$').hasMatch(code);
    setState(() {
      if (!valid) {
        note =
            'Le code doit faire 1 à 3 caractères (lettres ou chiffres), par exemple G.';
      } else if (labels.containsKey(code)) {
        note = 'Le code $code existe déjà.';
      } else if (label.isEmpty) {
        note = 'Donnez une signification à la proposition (par exemple Grève).';
      } else {
        labels[code] = label;
        codeController.clear();
        labelController.clear();
        _saved('Proposition ajoutée : ${_name(code)}.');
      }
    });
  }

  // ---------- Interface ----------

  Widget _dropdown(String label, String value, ValueChanged<String> onChanged) {
    final keys = labels.keys.toList();
    final current = keys.contains(value) ? value : keys.first;
    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: current,
          isExpanded: true,
          items: [
            for (final entry in labels.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text('${entry.key} · ${entry.value}'),
              ),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }

  Widget _knowledgeCard(BuildContext context) => SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Base de connaissances',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            const Text(
              'Cette base est la même que celle de l’écran Projection : les faits appris ici sont aussi inscrits dans le graphe de connaissances, et inversement.',
            ),
            const SizedBox(height: 14),
            const Text('Faits connus (cochez ce qui est vrai)'),
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in labels.entries)
                  FilterChip(
                    selected: facts.contains(entry.key),
                    label: Text('${entry.key} · ${entry.value}'),
                    onSelected: (selected) => setState(() {
                      selected ? facts.add(entry.key) : facts.remove(entry.key);
                      _clearResult();
                      _saved('');
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: _readGraph,
                  icon: const Icon(Icons.account_tree),
                  label:
                      const Text('Lire les faits du graphe de connaissances'),
                ),
                TextButton.icon(
                  onPressed: () => setState(() {
                    facts.clear();
                    _clearResult();
                    _saved('Tous les faits ont été oubliés.');
                  }),
                  icon: const Icon(Icons.delete_sweep),
                  label: const Text('Oublier tous les faits'),
                ),
              ],
            ),
            const Divider(height: 28),
            const Text('Règles de la base'),
            const SizedBox(height: 6),
            for (var i = 0; i < rules.length; i++)
              Row(
                children: [
                  Expanded(child: Text(rules[i].toString())),
                  IconButton(
                    tooltip: 'Supprimer cette règle',
                    onPressed: () => setState(() {
                      final removed = rules.removeAt(i);
                      _clearResult();
                      _saved('Règle supprimée : $removed.');
                    }),
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ],
              ),
            if (rules.isEmpty)
              const Text('Aucune règle : la base ne peut rien déduire.'),
            const SizedBox(height: 10),
            const Text('Nouvelle règle : si (prémisses) alors (conclusion)'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in labels.entries)
                  FilterChip(
                    selected: newPremises.contains(entry.key),
                    label: Text(entry.key),
                    tooltip: entry.value,
                    onSelected: (selected) => setState(() {
                      selected
                          ? newPremises.add(entry.key)
                          : newPremises.remove(entry.key);
                      note = '';
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            _dropdown(
              'Conclusion',
              newConclusion,
              (v) => setState(() {
                newConclusion = v;
                note = '';
              }),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    if (newPremises.isEmpty) {
                      setState(
                          () => note = 'Choisissez au moins une prémisse.');
                    } else if (newPremises.contains(newConclusion)) {
                      setState(() => note =
                          'La conclusion ne peut pas être aussi une prémisse.');
                    } else {
                      final added = _addRule(
                        Rule({...newPremises}, newConclusion),
                      );
                      if (added) {
                        setState(() => newPremises.clear());
                      }
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Ajouter la règle'),
                ),
                TextButton.icon(
                  onPressed: () => setState(() {
                    SharedKnowledge.resetRules();
                    _clearResult();
                    _saved('Règles par défaut rétablies.');
                  }),
                  icon: const Icon(Icons.restore),
                  label: const Text('Rétablir les règles par défaut'),
                ),
              ],
            ),
            const Divider(height: 28),
            const Text('Nouvelle proposition (par exemple G · Grève)'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 90,
                  child: TextField(
                    controller: codeController,
                    decoration: const InputDecoration(labelText: 'Code'),
                  ),
                ),
                SizedBox(
                  width: 240,
                  child: TextField(
                    controller: labelController,
                    decoration:
                        const InputDecoration(labelText: 'Signification'),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _addProposition,
                  icon: const Icon(Icons.add),
                  label: const Text('Ajouter la proposition'),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _casesEditor() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _dropdown(
            'Résultat à expliquer (conclusion de la règle induite)',
            conclusion,
            (v) => setState(() {
              conclusion = v;
              newCase.remove(v);
              _clearResult();
            }),
          ),
          const SizedBox(height: 14),
          const Text('Cas observés'),
          const SizedBox(height: 6),
          for (var i = 0; i < cases.length; i++)
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${cases[i].positive ? '＋' : '−'} circonstances ${_fmt(cases[i].props)} : '
                    '$conclusion ${cases[i].positive ? 'observé' : 'non observé'}',
                  ),
                ),
                IconButton(
                  tooltip: 'Supprimer ce cas',
                  onPressed: () => setState(() {
                    cases.removeAt(i);
                    _clearResult();
                  }),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          if (cases.isEmpty)
            const Text('Aucun cas : ajoutez des observations.'),
          const SizedBox(height: 10),
          const Text('Ajouter un cas : circonstances présentes'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry
                  in labels.entries.where((e) => e.key != conclusion))
                FilterChip(
                  selected: newCase.contains(entry.key),
                  label: Text(entry.key),
                  tooltip: entry.value,
                  onSelected: (selected) => setState(() {
                    selected
                        ? newCase.add(entry.key)
                        : newCase.remove(entry.key);
                  }),
                ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: newCaseResult,
            onChanged: (v) => setState(() => newCaseResult = v),
            title: Text('$conclusion est observé dans ce cas'),
            subtitle: const Text(
                'Désactivé : cas négatif, utile pour trouver un contre-exemple.'),
          ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  cases.add(_Case({...newCase}, newCaseResult));
                  newCase.clear();
                  _clearResult();
                }),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter ce cas'),
              ),
              TextButton.icon(
                onPressed: () => setState(() {
                  cases
                    ..clear()
                    ..addAll(const [
                      _Case({'M'}, true),
                      _Case({'M', 'T'}, true),
                      _Case({'C'}, false),
                    ]);
                  _clearResult();
                }),
                icon: const Icon(Icons.restore),
                label: const Text('Cas d’exemple'),
              ),
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeading(
            title: 'Raisonnement propositionnel',
            subtitle:
                'Déduction, résolution, abduction et induction sur la base de connaissances.',
          ),
          const SizedBox(height: 22),
          SoftInfo(
            child: Text(
              '${labels.entries.map((e) => '${e.key} = ${e.value}').join(' · ')}\n'
              'Règles : ${rules.isEmpty ? 'aucune' : rules.join(', ')}.',
            ),
          ),
          const SizedBox(height: 20),
          _knowledgeCard(context),
          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                  value: 0,
                  label: Text('Déduction'),
                  icon: Icon(Icons.arrow_forward),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text('Résolution'),
                  icon: Icon(Icons.flare),
                ),
                ButtonSegment(
                  value: 2,
                  label: Text('Abduction'),
                  icon: Icon(Icons.lightbulb_outline),
                ),
                ButtonSegment(
                  value: 3,
                  label: Text('Induction'),
                  icon: Icon(Icons.trending_up),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (value) => setState(() {
                mode = value.first;
                _clearResult();
              }),
            ),
          ),
          const SizedBox(height: 20),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_modeTitle(),
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 14),
                if (mode == 0)
                  Text(
                    'Applique les règles aux faits connus (${facts.isEmpty ? 'aucun' : (facts.toList()..sort()).join(', ')}) jusqu’à saturation.',
                  )
                else if (mode == 1)
                  _dropdown(
                      'But à prouver',
                      goal,
                      (v) => setState(() {
                            goal = v;
                            _clearResult();
                          }))
                else if (mode == 2)
                  _dropdown(
                      'Observation à expliquer',
                      observation,
                      (v) => setState(() {
                            observation = v;
                            _clearResult();
                          }))
                else
                  _casesEditor(),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: _run,
                  icon: const Icon(Icons.play_arrow),
                  label: Text(_buttonLabel()),
                ),
              ],
            ),
          ),
          if (resultTitle.isNotEmpty) ...[
            const SizedBox(height: 18),
            StatusBanner(
              title: resultTitle,
              message: resultSummary,
              success: success,
            ),
            if (pendingLearn.isNotEmpty) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _learn,
                icon: const Icon(Icons.school),
                label: Text(
                  'Apprendre ces faits : ${(pendingLearn.toList()..sort()).join(', ')}',
                ),
              ),
            ],
            for (final option in explanationOptions) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _assume(option),
                icon: const Icon(Icons.add_task),
                label: Text(
                    'Retenir l’hypothèse ${_fmt(option)} comme faits connus'),
              ),
            ],
            for (final rule in inducedRules) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _addRule(rule),
                icon: const Icon(Icons.rule),
                label: Text('Ajouter la règle $rule à la base'),
              ),
            ],
          ],
          if (note.isNotEmpty) ...[
            const SizedBox(height: 12),
            SoftInfo(child: Text(note)),
          ],
          if (resultTitle.isNotEmpty && steps.isNotEmpty) ...[
            const SizedBox(height: 18),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Étapes',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  for (var i = 0; i < steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 25,
                            height: 25,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AirColors.sky,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: AirColors.blue,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(steps[i])),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      );

  String _modeTitle() => switch (mode) {
        0 => 'Déduction par modus ponens',
        1 => 'Résolution par réfutation',
        2 => 'Abduction d’une cause possible',
        _ => 'Induction sur des observations',
      };

  String _buttonLabel() => switch (mode) {
        0 => 'Calculer les conséquences',
        1 => 'Prouver $goal par réfutation',
        2 => 'Chercher les hypothèses',
        _ => 'Induire des règles',
      };
}
