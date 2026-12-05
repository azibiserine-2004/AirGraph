import 'package:material_ui/material_ui.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

import '../domain.dart';
import '../sample_data.dart';
import '../widgets/common.dart';
import '../widgets/graph_editor.dart';

class LogicScreen extends StatefulWidget {
  const LogicScreen({super.key});

  @override
  State<LogicScreen> createState() => _LogicScreenState();
}

class _LogicScreenState extends State<LogicScreen> {
  static const engine = LogicEngine();
  ConceptGraph graph = transportGraph();
  LogicTranslation? translation;
  String? error;
  var editorVersion = 0;

  /// Lecture pas à pas : chaque concept et chaque relation devient un atome.
  List<String> _reading() {
    final t = translation!;
    final lines = <String>[];
    for (final n in graph.nodes.where((n) => n.kind == NodeKind.concept)) {
      final v = t.variables[n.id] ?? '?';
      lines.add(
        n.isGeneric
            ? '[${n.type} : *] → variable $v, quantifiée par ∃, atome ${n.type}($v)'
            : '[${n.type} : ${n.referent}] → constante $v, atome ${n.type}($v)',
      );
    }
    for (final r in graph.nodes.where((n) => n.kind == NodeKind.relation)) {
      final args = graph.arcs.where((a) => a.from == r.id).toList()
        ..sort((a, b) => a.argument.compareTo(b.argument));
      final names = args.map((a) => t.variables[a.to] ?? '?').join(', ');
      lines.add('(${r.label}) avec arcs numérotés 1..${args.length} → ${r.label}($names)');
    }
    return lines;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const PageHeading(
        title: 'Traduction logique',
        subtitle: 'Transformez un graphe en logique des prédicats et consultez les règles de hiérarchie.',
      ),
      const SizedBox(height: 22),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: SharedGraphs.representation.nodes.isEmpty
              ? null
              : () => setState(() {
                  graph = SharedGraphs.representation;
                  editorVersion++;
                  translation = null;
                  error = null;
                }),
          icon: const Icon(Icons.download),
          label: const Text('Traduire mon graphe (Représentation)'),
        ),
      ),
      const SizedBox(height: 12),
      GraphEditor(
        key: ValueKey(editorVersion),
        initialGraph: graph,
        onChanged: (value) {
          graph = value;
          if (translation != null || error != null) {
            setState(() {
              translation = null;
              error = null;
            });
          }
        },
        title: 'Graphe à traduire',
      ),
      const SizedBox(height: 18),
      Center(
        child: ElevatedButton.icon(
          onPressed: () {
            try {
              setState(() {
                translation = engine.translate(graph);
                error = null;
              });
            } on ArgumentError catch (exception) {
              setState(() {
                translation = null;
                error = exception.message.toString();
              });
            }
          },
          icon: const Icon(Icons.functions),
          label: const Text('Traduire en logique'),
        ),
      ),
      if (error != null) ...[
        const SizedBox(height: 18),
        StatusBanner(
          title: 'Graphe incomplet',
          message: error!,
          success: false,
        ),
      ],
      if (translation != null) ...[
        const SizedBox(height: 18),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Formule obtenue',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              Text(
                translation!.formula,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 14),
              const SoftInfo(
                child: Text(
                  'Le référent * introduit une variable quantifiée par ∃. Un individu devient une constante.',
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Lecture pas à pas',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              for (final line in _reading())
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text(line),
                ),
              const SizedBox(height: 14),
              const SoftInfo(
                child: Text(
                  'Lien avec la projection : si Q se projette dans K, alors la formule de Q se déduit de la formule de K (en ajoutant les règles de hiérarchie ci-dessous). Projeter revient donc à déduire.',
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 20),
      SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Règles de hiérarchie',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            for (final rule in engine.hierarchyRules(TypeHierarchy.aviation))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Text(rule),
              ),
          ],
        ),
      ),
    ],
  );
}
