import 'package:flutter/material.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

import '../domain.dart';
import '../local_graph_store.dart';
import '../widgets/common.dart';
import '../widgets/graph_editor.dart';

class RepresentationScreen extends StatefulWidget {
  const RepresentationScreen({super.key});

  @override
  State<RepresentationScreen> createState() => _RepresentationScreenState();
}

class _RepresentationScreenState extends State<RepresentationScreen> {
  final store = const LocalGraphStore();
  // Le graphe est repris depuis la mémoire partagée : il ne disparaît plus
  // quand on change d'écran.
  ConceptGraph graph = SharedGraphs.representation;
  var version = 0;
  String? message;
  List<String>? problems;

  void _notify(String value) => setState(() => message = value);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeading(
            title: 'Représentation des phrases',
            subtitle:
                'Construisez vous-même les concepts, relations et arcs numérotés.',
          ),
          const SizedBox(height: 22),
          const SoftInfo(
            child: Text(
              'Aucune analyse automatique : la phrase sert uniquement de support à votre réflexion.\n'
              'Les types et les relations se choisissent dans des listes du domaine aérien (Passager, Billet, Vol, Avion, Airbus A320…).\n'
              'Relations : Réserve (Passager, Billet) · Émet (Compagnie aérienne, Billet) · '
              'Transporte (Passager, Avion) · Subit (Vol, Événement) · Atterrit à (Avion, Aéroport).',
            ),
          ),
          const SizedBox(height: 18),
          const TextField(
            decoration: InputDecoration(
              labelText: 'Phrase de travail (facultative)',
              hintText:
                  'Ex. Un passager réserve un billet auprès d’une compagnie aérienne.',
            ),
          ),
          const SizedBox(height: 18),
          GraphEditor(
            key: ValueKey(version),
            initialGraph: graph,
            onChanged: (value) {
              graph = value;
              SharedGraphs.representation = value;
              if (problems != null) setState(() => problems = null);
            },
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: () =>
                    setState(() => problems = AviationDomain.validate(graph, requireConnected: true)),
                icon: const Icon(Icons.rule),
                label: const Text('Vérifier le domaine aérien'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final loaded = await store.load('representation');
                  if (!mounted) return;
                  if (loaded == null) {
                    _notify('Aucun graphe enregistré sur cet appareil.');
                  } else {
                    setState(() {
                      graph = loaded;
                      SharedGraphs.representation = loaded;
                      version++;
                      problems = null;
                      message = 'Graphe restauré depuis le stockage local.';
                    });
                  }
                },
                icon: const Icon(Icons.restore),
                label: const Text('Restaurer'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  if (graph.nodes.isEmpty) {
                    _notify(
                      'Le graphe est vide : il n’y a rien à enregistrer. Construisez d’abord un graphe.',
                    );
                    return;
                  }
                  await store.save('representation', graph);
                  if (!mounted) return;
                  _notify('Graphe enregistré localement.');
                },
                icon: const Icon(Icons.save_outlined),
                label: const Text('Enregistrer localement'),
              ),
            ],
          ),
          if (problems != null) ...[
            const SizedBox(height: 14),
            StatusBanner(
              title: problems!.isEmpty
                  ? 'Graphe conforme au domaine aérien'
                  : 'Graphe incomplet ou incohérent',
              message: problems!.isEmpty
                  ? 'Types, relations et arguments sont corrects.'
                  : problems!.join('\n'),
              success: problems!.isEmpty,
            ),
          ],
          if (message != null) ...[
            const SizedBox(height: 14),
            StatusBanner(
              title: 'Stockage local',
              message: message!,
              success: !message!.startsWith('Aucun'),
            ),
          ],
        ],
      );
}
