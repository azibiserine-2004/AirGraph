import 'package:shared_preferences/shared_preferences.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

class LocalGraphStore {
  const LocalGraphStore();

  Future<void> save(String key, ConceptGraph graph) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('airgraph.$key', graph.encode());
  }

  Future<ConceptGraph?> load(String key) async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString('airgraph.$key');
    return value == null ? null : ConceptGraph.decode(value);
  }
}
