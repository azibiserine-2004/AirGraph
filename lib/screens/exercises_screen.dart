import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

import '../sample_data.dart';
import '../widgets/common.dart';

class _Exercise {
  const _Exercise(
    this.title,
    this.question,
    this.answers,
    this.correct,
    this.correction,
  );
  final String title;
  final String question;
  final List<String> answers;
  final int Function() correct;
  final String correction;
}

class ExercisesScreen extends StatefulWidget {
  const ExercisesScreen({super.key});

  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen> {
  static const graphEngine = GraphEngine();
  static const logicEngine = LogicEngine();
  static const reasoningEngine = ReasoningEngine();
  late final exercises = <_Exercise>[
    _Exercise(
      'Concepts et référents',
      'Que représente [Avion : *] ?',
      ['Un avion quelconque', 'Un avion nommé *', 'Une relation'],
      () => 0,
      '* est le référent générique : le concept ne désigne aucun individu précis.',
    ),
    _Exercise(
      'Relations et arcs',
      'Dans Transporte(1: Passager, 2: Avion), que signifie le numéro 2 ?',
      ['Le deuxième dessin', 'La place d’argument de l’avion', 'Deux avions'],
      () => 1,
      'Le numéro porté par l’arc fixe l’ordre des arguments de la relation.',
    ),
    _Exercise(
      'Projection',
      'Le motif [Avion : *] se projette-t-il sur [Airbus A320 : F-AGRA] ?',
      ['Oui', 'Non'],
      () =>
          graphEngine
              .project(
                transportGraph().copyWith(
                  nodes: transportGraph().nodes
                      .map(
                        (n) => n.id == 'a320'
                            ? n.copyWith(type: 'Avion', referent: '*')
                            : n,
                      )
                      .toList(),
                ),
                transportGraph(),
              )
              .exists
          ? 0
          : 1,
      'Oui : Airbus A320 est un sous-type transitif d’Avion et * accepte un individu.',
    ),
    _Exercise(
      'Généralisation',
      'Quel chemin généralise Airbus A320 ?',
      [
        'Airbus A320 → Avion cargo',
        'Airbus A320 → Avion commercial → Avion → Moyen de transport',
        'Airbus A320 → Billet',
      ],
      () => TypeHierarchy.aviation.ancestors('Airbus A320').length == 3 ? 1 : 0,
      'La hiérarchie contient trois super-types successifs.',
    ),
    _Exercise(
      'Traduction logique',
      'Quel symbole apparaît pour un concept générique ?',
      ['∀ seulement', '∃ avec une variable', 'Aucun quantificateur'],
      () =>
          logicEngine
              .translate(
                transportGraph().copyWith(
                  nodes: transportGraph().nodes
                      .map(
                        (n) => n.id == 'a320' ? n.copyWith(referent: '*') : n,
                      )
                      .toList(),
                ),
              )
              .formula
              .startsWith('∃')
          ? 1
          : 2,
      'Chaque référent * devient une variable quantifiée existentiellement.',
    ),
    _Exercise(
      'Raisonnement',
      'Avec M et les règles M→R, R→C, que déduit-on ?',
      ['R seulement', 'R puis C', 'T puis R'],
      () =>
          reasoningEngine
              .forwardChain({'M'}, ReasoningEngine.aviationRules)
              .facts
              .containsAll({'R', 'C'})
          ? 1
          : 0,
      'Deux applications du modus ponens produisent R, puis C.',
    ),
  ];
  int? active;
  int? selected;
  bool checked = false;
  final completed = <int>{};

  void _open(int index) => setState(() {
    active = index;
    selected = null;
    checked = false;
  });

  @override
  Widget build(BuildContext context) {
    if (active != null) return _exercise(context, active!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          eyebrow: 'APPRENDRE EN PRATIQUANT',
          title: 'Exercices interactifs',
          subtitle: 'Vérifiez vos connaissances avec une correction expliquée.',
        ),
        const SizedBox(height: 22),
        SoftInfo(
          child: Row(
            children: [
              const Icon(Icons.fact_check_outlined, color: AirColors.blue),
              const SizedBox(width: 12),
              Text(
                '${completed.length} / ${exercises.length} exercices réussis',
              ),
              const SizedBox(width: 18),
              Expanded(
                child: LinearProgressIndicator(
                  value: completed.length / exercises.length,
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth > 900
                ? 3
                : constraints.maxWidth > 560
                ? 2
                : 1;
            const gap = 16.0;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < exercises.length; i++)
                  SizedBox(
                    width: width,
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _open(i),
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                completed.contains(i)
                                    ? Icons.check_circle
                                    : Icons.fact_check_outlined,
                                color: completed.contains(i)
                                    ? AirColors.success
                                    : AirColors.blue,
                              ),
                              const SizedBox(height: 18),
                              Text(
                                'EXERCICE 0${i + 1}',
                                style: const TextStyle(
                                  color: AirColors.muted,
                                  fontSize: 9,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                exercises[i].title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Une question et sa correction détaillée.',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _exercise(BuildContext context, int index) {
    final exercise = exercises[index];
    final correct = exercise.correct();
    final success = checked && selected == correct;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: () => setState(() => active = null),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Tous les exercices'),
        ),
        const SizedBox(height: 16),
        PageHeading(
          eyebrow: 'EXERCICE 0${index + 1} · ${exercise.title.toUpperCase()}',
          title: exercise.title,
          subtitle: exercise.question,
        ),
        const SizedBox(height: 24),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < exercise.answers.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      backgroundColor: checked && i == correct
                          ? const Color(0xFFEAF9F1)
                          : selected == i
                          ? AirColors.sky
                          : Colors.white,
                      side: BorderSide(
                        color: checked && i == correct
                            ? AirColors.success
                            : selected == i
                            ? AirColors.blue
                            : AirColors.border,
                      ),
                    ),
                    onPressed: checked
                        ? null
                        : () => setState(() => selected = i),
                    child: Text(
                      '${String.fromCharCode(65 + i)}. ${exercise.answers[i]}',
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              if (!checked)
                ElevatedButton(
                  onPressed: selected == null
                      ? null
                      : () => setState(() {
                          checked = true;
                          if (selected == correct) completed.add(index);
                        }),
                  child: const Text('Vérifier ma réponse'),
                )
              else ...[
                StatusBanner(
                  title: success ? 'Bonne réponse' : 'À revoir',
                  message: exercise.correction,
                  success: success,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () => _open(index),
                      child: const Text('Réessayer'),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () => index < exercises.length - 1
                          ? _open(index + 1)
                          : setState(() => active = null),
                      child: Text(
                        index < exercises.length - 1
                            ? 'Exercice suivant'
                            : 'Voir ma progression',
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
