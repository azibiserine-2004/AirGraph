import 'package:material_ui/material_ui.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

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

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const PageHeading(
        title: 'Traduction logique',
        subtitle: 'Transformez un graphe en logique des prédicats et consultez les règles de hiérarchie.',
      ),
      const SizedBox(height: 22),
      GraphEditor(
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
              SelectableText(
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
                child: SelectableText(rule),
              ),
          ],
        ),
      ),
    ],
  );
}
