import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_theme.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

import '../domain.dart';
import '../sample_data.dart';
import '../widgets/common.dart';
import '../widgets/graph_editor.dart';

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
  static const _storageKey = 'airgraph.exercises.completed';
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
      () => graphEngine
              .project(
                transportGraph().copyWith(
                  nodes: transportGraph()
                      .nodes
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
      () => logicEngine
              .translate(
                transportGraph().copyWith(
                  nodes: transportGraph()
                      .nodes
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
      () => reasoningEngine
              .forwardChain({'M'}, ReasoningEngine.aviationRules)
              .facts
              .containsAll({'R', 'C'})
          ? 1
          : 0,
      'Deux applications du modus ponens produisent R, puis C.',
    ),
    _Exercise(
      'Jointure',
      'Joindre deux graphes qui partagent exactement le concept [Airbus A320 : F-AGRA] donne…',
      [
        'Deux concepts F-AGRA séparés',
        'Un seul concept F-AGRA relié aux deux graphes',
        'Un graphe vide',
      ],
      () => 1,
      'La jointure fusionne les concepts identiques (même type et même référent) ; les relations des deux graphes se rattachent alors au même concept. On supprime ensuite les relations en double (simplification).',
    ),
    _Exercise(
      'Résolution par réfutation',
      'Avec le fait M et les règles M→R, R→C, comment prouve-t-on C par réfutation ?',
      [
        'On ajoute ¬C et on cherche la clause vide □',
        'On ajoute C et on cherche une contradiction',
        'On supprime les règles',
      ],
      () => reasoningEngine.proveByRefutation(
              {'M'}, ReasoningEngine.aviationRules, 'C').proved
          ? 0
          : 1,
      'On suppose le contraire (¬C) et on résout avec les clauses ¬M∨R, ¬R∨C et M jusqu’à obtenir □ : ¬C est contradictoire, donc C est prouvé.',
    ),
    _Exercise(
      'Abduction',
      'On observe le retard R. Quelles causes possibles propose l’abduction ?',
      ['M ou T', 'C seulement', 'Aucune'],
      () => reasoningEngine
              .abduct({'R'}, ReasoningEngine.aviationRules, const <String>{})
              .toSet()
              .containsAll({'M', 'T'})
          ? 0
          : 2,
      'L’abduction remonte les règles à l’envers : R est conclusion de M→R et de T→R, donc M (météo) ou T (panne) sont des explications possibles. Ce sont des hypothèses, pas des preuves.',
    ),
    _Exercise(
      'Induction',
      'Les cas observés avec M ont tous R, mais un cas sans M a aussi R. Peut-on induire la règle M→R comme seule cause ?',
      [
        'Oui, elle est toujours vraie',
        'Elle reste plausible, mais elle n’explique pas tous les retards',
        'Non, il faut la supprimer',
      ],
      () => 1,
      'L’induction généralise à partir d’exemples : elle n’est jamais certaine. Un contre-exemple (retard sans mauvaise météo) montre que M n’est pas la seule cause ; ici T→R existe aussi.',
    ),
    _Exercise(
      'Projection et déduction',
      'Si Q se projette dans K, que peut-on dire des formules logiques ?',
      [
        'La formule de Q se déduit de celle de K',
        'La formule de K se déduit de celle de Q',
        'Aucun lien',
      ],
      () => 0,
      'Projection et déduction coïncident : Q se projette dans K exactement quand formule(Q) est conséquence de formule(K) (avec les règles de hiérarchie des types).',
    ),
    _Exercise(
      'Ordre des arguments',
      'Transporte(1: Passager, 2: Avion) et Transporte(1: Avion, 2: Passager) sont-ils équivalents ?',
      ['Oui', 'Non : l’ordre des arcs change le sens'],
      () => 1,
      'Les numéros des arcs fixent le rôle de chaque concept. Inverser 1 et 2 change la signification ; la projection compare aussi cet ordre.',
    ),
    _Exercise(
      'Hiérarchie des relations',
      'Q cherche Transporte(Passager, Avion) et K contient Embarque sur(Passager, Avion). Q se projette-t-il dans K ?',
      [
        'Oui : Embarque sur est une sous-relation de Transporte',
        'Non : les noms des relations sont différents',
      ],
      () => 0,
      'Les relations ont aussi une hiérarchie : Embarque sur ⊑ Transporte. Si un passager embarque sur un avion, alors cet avion le transporte. L’inverse est faux : Transporte ne se projette pas dans Embarque sur.',
    ),
    _Exercise(
      'Jointure par restriction',
      'Les graphes [Avion : F-AGRA] et [Airbus A320 : F-AGRA] sont joints par restriction. Quel type garde le concept fusionné ?',
      ['Avion', 'Airbus A320', 'Les deux concepts restent séparés'],
      () => 1,
      'Même individu F-AGRA et types liés par la hiérarchie : on fusionne et on garde le type le plus précis, Airbus A320. La jointure simple, elle, laisserait deux concepts.',
    ),
    _Exercise(
      'Preuve par déduction',
      'Pour vérifier qu’un graphe-question Q se projette dans K, quel calcul logique équivalent peut-on faire ?',
      [
        'Déduire formule(Q) de formule(K) et des règles de hiérarchie',
        'Déduire formule(K) de formule(Q)',
        'Comparer seulement le nombre de concepts',
      ],
      () => 0,
      'Les ∃ de K deviennent des constantes, les ∃ de Q des variables à instancier : si une substitution rend tous les atomes de Q vrais dans K (hiérarchie incluse), Q est déduit. L’écran Projection montre les deux calculs côte à côte.',
    ),
  ];
  int? active;
  int? selected;
  bool checked = false;
  final completed = <int>{};
  ConceptGraph constructionGraph = const ConceptGraph();
  bool constructionChecked = false;
  bool constructionSuccess = false;
  bool constructionActive = false;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_storageKey) ?? const <String>[];
      if (!mounted) return;
      setState(() {
        completed
          ..clear()
          ..addAll(saved.map(int.tryParse).whereType<int>());
      });
    } catch (_) {}
  }

  Future<void> _saveProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _storageKey,
        completed.map((index) => '$index').toList(),
      );
    } catch (_) {}
  }

  ConceptGraph get _constructionTarget => const ConceptGraph(
        nodes: [
          GraphNode(
            id: 'passenger',
            label: 'Passager',
            kind: NodeKind.concept,
            type: 'Passager',
            referent: '*',
            position: GraphPoint(80, 100),
          ),
          GraphNode(
            id: 'ticket',
            label: 'Billet',
            kind: NodeKind.concept,
            type: 'Billet',
            referent: '*',
            position: GraphPoint(300, 100),
          ),
          GraphNode(
            id: 'reserve',
            label: 'Réserve',
            kind: NodeKind.relation,
            position: GraphPoint(190, 190),
          ),
        ],
        arcs: [
          GraphArc(id: 'a1', from: 'reserve', to: 'passenger', argument: 1),
          GraphArc(id: 'a2', from: 'reserve', to: 'ticket', argument: 2),
        ],
      );

  void _checkConstruction() {
    final problems = AviationDomain.validate(constructionGraph);
    final success = problems.isEmpty &&
        graphEngine.project(constructionGraph, _constructionTarget).exists;
    setState(() {
      constructionChecked = true;
      constructionSuccess = success;
      if (success) {
        completed.add(exercises.length);
        _saveProgress();
      }
    });
  }

  void _open(int index) => setState(() {
        active = index;
        constructionActive = false;
        selected = null;
        checked = false;
      });

  void _openConstruction() => setState(() {
        active = null;
        constructionActive = true;
        constructionChecked = false;
        constructionSuccess = false;
      });

  Widget _constructionExercise(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => setState(() => constructionActive = false),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Tous les exercices'),
          ),
          const SizedBox(height: 16),
          const PageHeading(
            eyebrow: 'CONSTRUCTION GUIDÉE',
            title: 'Représenter une phrase',
            subtitle: 'Un passager réserve un billet.',
          ),
          const SizedBox(height: 24),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GraphEditor(
                  key: const ValueKey('construction-exercise'),
                  initialGraph: constructionGraph,
                  compact: true,
                  onChanged: (value) => setState(() {
                    constructionGraph = value;
                    constructionChecked = false;
                    constructionSuccess = false;
                  }),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _checkConstruction,
                  icon: const Icon(Icons.fact_check_outlined),
                  label: const Text('Vérifier la construction'),
                ),
                if (constructionChecked) ...[
                  const SizedBox(height: 12),
                  StatusBanner(
                    title: constructionSuccess
                        ? 'Construction correcte'
                        : 'Construction à revoir',
                    message: constructionSuccess
                        ? 'Votre graphe respecte les types, la relation Réserve et l’ordre des arguments.'
                        : 'Ajoutez un Passager, un Billet, la relation Réserve et les deux arcs dans l’ordre 1 puis 2.',
                    success: constructionSuccess,
                  ),
                ],
              ],
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    if (constructionActive) return _constructionExercise(context);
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
                                  fontSize: 12,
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
                SizedBox(
                  width: width,
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _openConstruction,
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              constructionSuccess
                                  ? Icons.check_circle
                                  : Icons.account_tree_outlined,
                              color: constructionSuccess
                                  ? AirColors.success
                                  : AirColors.blue,
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'CONSTRUCTION',
                              style: TextStyle(
                                color: AirColors.muted,
                                fontSize: 12,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Construire un graphe',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Construisez la phrase et faites-la corriger par le moteur de projection.',
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton(
                              key: const ValueKey('open-construction'),
                              onPressed: _openConstruction,
                              child: const Text('Ouvrir la construction'),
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
                    onPressed:
                        checked ? null : () => setState(() => selected = i),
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
                            if (selected == correct) {
                              completed.add(index);
                              _saveProgress();
                            }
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
