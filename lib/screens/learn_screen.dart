import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../app_theme.dart';
import '../sample_data.dart';
import '../widgets/common.dart';
import '../widgets/graph_canvas.dart';

class _Lesson {
  const _Lesson(this.title, this.summary, this.keyPoint, this.example);
  final String title;
  final String summary;
  final String keyPoint;
  final String example;
}

const _lessons = [
  _Lesson(
    'Introduction aux graphes conceptuels',
    'Un graphe conceptuel rend une connaissance explicite grâce à des nœuds et des arcs.',
    'Les concepts portent les entités ; les relations organisent leurs rôles.',
    'Un passager réserve un billet.',
  ),
  _Lesson(
    'Les concepts',
    'Un concept possède un type et un référent : * pour un générique, ou un individu.',
    '[Avion : *] désigne un avion quelconque ; [Avion : F-AGRA] un individu.',
    'Airbus A320 est un type spécialisé d’Avion.',
  ),
  _Lesson(
    'Les relations et les arcs',
    'Une relation ovale relie plusieurs concepts. Les arcs numérotés ordonnent ses arguments.',
    'Pour une relation à deux arguments, l’argument 1 entre dans la relation et le dernier argument 2 en sort.',
    '[Passager] → (Réserve) : l’argument 1 entre dans « Réserve » ; « Réserve » → [Billet] : l’argument 2 en sort.',
  ),
  _Lesson(
    'Représentation des phrases',
    'Repérez manuellement concepts, relations et ordre des arguments.',
    'La phrase est un support ; AirGraph ne prétend pas l’analyser automatiquement.',
    '« Alice voyage dans F-AGRA » devient deux concepts et une relation.',
  ),
  _Lesson(
    'La projection',
    'La projection cherche un homomorphisme qui préserve relations et ordre.',
    'Un concept recherché peut viser le même type ou un sous-type disponible.',
    '[Avion : *] peut se projeter sur [Airbus A320 : F-AGRA].',
  ),
  _Lesson(
    'La généralisation',
    'Remplacez un type par un supertype ou un individu par le générique *.',
    'Airbus A320 → Avion commercial → Avion → Moyen de transport.',
    '[Airbus A320 : F-AGRA] devient [Avion : *].',
  ),
  _Lesson(
    'La spécialisation',
    'Restreignez un type, joignez des concepts identiques et retirez les doublons.',
    'Avion se spécialise en Avion commercial, Avion cargo ou Avion privé.',
    'Deux graphes partageant [Avion : *] peuvent être joints sur ce concept.',
  ),
];

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  int? selected;
  final completed = <int>{};
  static const _storageKey = 'airgraph.lessons.done';

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  /// Retrouve les leçons déjà terminées (sauvegardées dans le navigateur).
  Future<void> _loadProgress() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getStringList(_storageKey) ?? const <String>[];
      if (!mounted) return;
      setState(() {
        completed.addAll(
          saved
              .map(int.tryParse)
              .whereType<int>()
              .where((i) => i >= 0 && i < _lessons.length),
        );
      });
    } catch (_) {
      // Pas de stockage disponible : la progression reste en mémoire.
    }
  }

  Future<void> _saveProgress() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setStringList(
        _storageKey,
        completed.map((i) => '$i').toList(),
      );
    } catch (_) {
      // Sauvegarde impossible : on continue sans.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (selected != null) return _detail(context, selected!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          eyebrow: 'LES FONDAMENTAUX',
          title: 'Apprendre les graphes conceptuels',
          subtitle:
              'Sept notions, des exemples visuels et une progression sans compte.',
        ),
        const SizedBox(height: 24),
        SoftInfo(
          child: Row(
            children: [
              const Icon(Icons.menu_book_outlined, color: AirColors.blue),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${completed.length} leçons terminées sur ${_lessons.length}.',
                ),
              ),
              SizedBox(
                width: 180,
                child: LinearProgressIndicator(
                  value: completed.length / _lessons.length,
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth > 950
                ? 3
                : constraints.maxWidth > 580
                    ? 2
                    : 1;
            const gap = 16.0;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < _lessons.length; i++)
                  SizedBox(
                    width: width,
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => setState(() => selected = i),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AirColors.sky,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.account_tree_outlined,
                                      color: AirColors.blue,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    completed.contains(i)
                                        ? 'TERMINÉE ✓'
                                        : 'LEÇON 0${i + 1}',
                                    style: const TextStyle(
                                      color: AirColors.muted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Text(
                                _lessons[i].title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 9),
                              Text(_lessons[i].summary),
                              const SizedBox(height: 18),
                              const Text(
                                'Comprendre cette notion →',
                                style: TextStyle(
                                  color: AirColors.blue,
                                  fontWeight: FontWeight.w600,
                                ),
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

  Widget _detail(BuildContext context, int index) {
    final lesson = _lessons[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: () => setState(() => selected = null),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Toutes les leçons'),
        ),
        const SizedBox(height: 16),
        PageHeading(
          eyebrow: 'LEÇON 0${index + 1}',
          title: lesson.title,
          subtitle: lesson.summary,
        ),
        const SizedBox(height: 24),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SoftInfo(child: Text('À retenir : ${lesson.keyPoint}')),
              const SizedBox(height: 24),
              Text(
                'Exemple aérien',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text('« ${lesson.example} »'),
              const SizedBox(height: 18),
              GraphCanvas(
                graph: index == 5 ? transportGraph() : reservationGraph(),
                height: 330,
              ),
              if (index == 2) ...[
                const SizedBox(height: 14),
                const SoftInfo(
                  child: Text(
                    'Les numéros 1 et 2 sont portés par les arcs : ils fixent les places des arguments dans la relation.',
                  ),
                ),
              ],
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed: () => setState(() {
                  completed.add(index);
                  _saveProgress();
                  selected = index == _lessons.length - 1 ? null : index + 1;
                }),
                icon: const Icon(Icons.check),
                label: Text(
                  index == _lessons.length - 1
                      ? 'Terminer le parcours'
                      : 'J’ai compris · Leçon suivante',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
