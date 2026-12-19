import 'package:shared_preferences/shared_preferences.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

import 'domain.dart';

/// Sauvegarde de la base de connaissances partagée (graphe, faits, règles,
/// propositions) dans le navigateur, pour la retrouver au prochain lancement.
abstract final class KnowledgeStore {
  static const _graphKey = 'airgraph.knowledge.graph';
  static const _factsKey = 'airgraph.knowledge.facts';
  static const _rulesKey = 'airgraph.knowledge.rules';
  static const _labelsKey = 'airgraph.knowledge.labels';

  static String _encodeRule(Rule rule) =>
      '${(rule.premises.toList()..sort()).join(',')}>${rule.conclusion}';

  static Rule? _decodeRule(String text) {
    final parts = text.split('>');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) return null;
    return Rule(parts[0].split(',').toSet(), parts[1]);
  }

  /// Charge la base une seule fois par session.
  static Future<void> ensureLoaded() async {
    if (SharedKnowledge.loaded) return;
    SharedKnowledge.loaded = true;
    try {
      final preferences = await SharedPreferences.getInstance();
      final graph = preferences.getString(_graphKey);
      if (graph != null) SharedKnowledge.graph = ConceptGraph.decode(graph);
      final facts = preferences.getStringList(_factsKey);
      if (facts != null) {
        SharedKnowledge.facts
          ..clear()
          ..addAll(facts);
      }
      final rules = preferences.getStringList(_rulesKey);
      if (rules != null) {
        final decoded = rules.map(_decodeRule).whereType<Rule>().toList();
        SharedKnowledge.rules
          ..clear()
          ..addAll(decoded);
      }
      final labels = preferences.getStringList(_labelsKey);
      if (labels != null && labels.isNotEmpty) {
        SharedKnowledge.labels.clear();
        for (final entry in labels) {
          final index = entry.indexOf('=');
          if (index > 0) {
            SharedKnowledge.labels[entry.substring(0, index)] =
                entry.substring(index + 1);
          }
        }
      }
    } catch (_) {
      // Pas de stockage disponible : l'application fonctionne en mémoire.
    }
  }

  static Future<void> save() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_graphKey, SharedKnowledge.graph.encode());
      await preferences.setStringList(
        _factsKey,
        SharedKnowledge.facts.toList(),
      );
      await preferences.setStringList(
        _rulesKey,
        SharedKnowledge.rules.map(_encodeRule).toList(),
      );
      await preferences.setStringList(
        _labelsKey,
        SharedKnowledge.labels.entries
            .map((e) => '${e.key}=${e.value}')
            .toList(),
      );
    } catch (_) {
      // Sauvegarde impossible : on continue sans.
    }
  }
}
