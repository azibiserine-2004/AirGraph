class TypeHierarchy {
  const TypeHierarchy(this.parentByType);

  final Map<String, String> parentByType;

  static const aviation = TypeHierarchy({
    'Airbus A320': 'Avion commercial',
    'Boeing 737': 'Avion commercial',
    'Avion commercial': 'Avion',
    'Avion cargo': 'Avion',
    'Avion privé': 'Avion',
    'Avion': 'Moyen de transport',
  });

  bool isSameOrSubtype(String candidate, String expected) {
    String? current = candidate;
    while (current != null) {
      if (current == expected) return true;
      current = parentByType[current];
    }
    return false;
  }

  List<String> ancestors(String type) {
    final result = <String>[];
    String? current = parentByType[type];
    while (current != null) {
      result.add(current);
      current = parentByType[current];
    }
    return result;
  }

  List<String> children(String type) => parentByType.entries
      .where((entry) => entry.value == type)
      .map((entry) => entry.key)
      .toList();
}
