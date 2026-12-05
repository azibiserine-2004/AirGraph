import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

import '../widgets/common.dart';

class ReasoningScreen extends StatefulWidget {
  const ReasoningScreen({super.key});

  @override
  State<ReasoningScreen> createState() => _ReasoningScreenState();
}

class _ReasoningScreenState extends State<ReasoningScreen> {
  static const engine = ReasoningEngine();
  final facts = <String>{'M'};
  var mode = 0;
  var observation = 'R';
  var inductionCounterExample = false;
  String resultTitle = '';
  String resultSummary = '';
  List<String> steps = const [];
  bool success = true;
  // Faits déduits que la base peut apprendre, et dernier message d'apprentissage.
  Set<String> pendingLearn = <String>{};
  String learnedNote = '';

  static const labels = {
    'M': 'Météo mauvaise',
    'T': 'Panne technique',
    'R': 'Retard',
    'C': 'Correspondance manquée',
  };

  void _run() {
    pendingLearn = <String>{};
    learnedNote = '';
    switch (mode) {
      case 0:
        final result = engine.forwardChain(
          facts,
          ReasoningEngine.aviationRules,
        );
        setState(() {
          success = true;
          resultTitle = 'Clôture déductive calculée';
          resultSummary =
              'Faits obtenus : ${result.facts.map((f) => '$f (${labels[f]})').join(', ')}.';
          steps = result.steps;
          pendingLearn = {...result.facts}.difference(facts);
        });
        break;
      case 1:
        final result = engine.proveByRefutation(
          facts,
          ReasoningEngine.aviationRules,
          'C',
        );
        setState(() {
          success = result.proved;
          resultTitle = result.proved
              ? 'C est prouvé par réfutation'
              : 'Preuve impossible';
          resultSummary = result.proved
              ? 'La négation ¬C conduit à la clause vide.'
              : 'Les faits ne permettent pas d’obtenir C.';
          steps = result.steps;
          pendingLearn = result.proved && !facts.contains('C')
              ? <String>{'C'}
              : <String>{};
        });
        break;
      case 2:
        final explanations = engine.abduct(
          {observation},
          ReasoningEngine.aviationRules,
          const <String>{},
        );
        setState(() {
          success = explanations.isNotEmpty;
          resultTitle = 'Hypothèses explicatives';
          resultSummary = explanations.isEmpty
              ? 'Aucune nouvelle hypothèse minimale trouvée.'
              : explanations
                    .map((item) => '$item (${labels[item]})')
                    .join(' ou ');
          steps = [
            'Observation : $observation (${labels[observation]}).',
            for (final item in explanations)
              '$item peut expliquer $observation (hypothèse à vérifier).',
          ];
        });
        break;
      default:
        final negatives = inductionCounterExample
            ? [
                {'M'},
              ]
            : [
                {'T', 'R'},
              ];
        final result = engine.induce('M', 'R', [
          {'M', 'R'},
          {'M', 'R', 'C'},
        ], negatives);
        setState(() {
          success = result.rule != null;
          resultTitle = result.rule == null ? 'Règle réfutée' : 'Règle induite';
          resultSummary = result.rule == null
              ? 'Un contre-exemple contient M sans R.'
              : 'Les observations soutiennent M → R.';
          steps = [
            'Observations positives : {M, R} et {M, R, C}.',
            'Observations négatives : ${negatives.map((set) => '{${set.join(', ')}}').join(', ')}.',
            if (result.counterExamples.isNotEmpty)
              'Contre-exemple détecté : ${result.counterExamples.first}.',
          ];
        });
        break;
    }
  }

  /// La base apprend : les faits déduits deviennent des faits connus.
  void _learn() => setState(() {
    final added = pendingLearn.toList()..sort();
    facts.addAll(pendingLearn);
    pendingLearn = <String>{};
    learnedNote =
        'La base a appris : ${added.map((f) => '$f (${labels[f]})').join(', ')}. '
        'Faits connus maintenant : ${(facts.toList()..sort()).join(', ')}.';
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const PageHeading(
        title: 'Raisonnement propositionnel',
        subtitle: 'Déduction, résolution, abduction et induction sur un scénario aérien.',
      ),
      const SizedBox(height: 22),
      const SoftInfo(
        child: Text(
          'M = météo mauvaise · T = panne · R = retard · C = correspondance manquée\n'
          'Règles : M → R, T → R, R → C.',
        ),
      ),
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
            resultTitle = '';
          }),
        ),
      ),
      const SizedBox(height: 20),
      SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_modeTitle(), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            if (mode < 2) ...[
              const Text('Faits initiaux'),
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
                        selected
                            ? facts.add(entry.key)
                            : facts.remove(entry.key);
                        resultTitle = '';
                      }),
                    ),
                ],
              ),
              TextButton.icon(
                onPressed: () => setState(() {
                  facts.clear();
                  resultTitle = '';
                }),
                icon: const Icon(Icons.delete_sweep),
                label: const Text('Oublier tous les faits'),
              ),
            ] else if (mode == 2) ...[
              DropdownButtonFormField<String>(
                initialValue: observation,
                decoration: const InputDecoration(
                  labelText: 'Observation à expliquer',
                ),
                items: const [
                  DropdownMenuItem(value: 'R', child: Text('R · Retard')),
                  DropdownMenuItem(
                    value: 'C',
                    child: Text('C · Correspondance manquée'),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => observation = value ?? observation),
              ),
            ] else ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: inductionCounterExample,
                onChanged: (value) =>
                    setState(() => inductionCounterExample = value),
                title: const Text('Ajouter le contre-exemple {M, ¬R}'),
                subtitle: const Text('La règle M → R doit alors être rejetée.'),
              ),
            ],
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
            label: Text('Apprendre ces faits : ${(pendingLearn.toList()..sort()).join(', ')}'),
          ),
        ],
        if (learnedNote.isNotEmpty) ...[
          const SizedBox(height: 12),
          SoftInfo(child: Text(learnedNote)),
        ],
        const SizedBox(height: 18),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Étapes', style: Theme.of(context).textTheme.titleMedium),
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
                            fontSize: 11,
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
    1 => 'Prouver C par réfutation',
    2 => 'Chercher les hypothèses',
    _ => 'Induire la règle M → R',
  };
}
