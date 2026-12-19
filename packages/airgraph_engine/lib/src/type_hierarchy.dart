class TypeHierarchy {
  const TypeHierarchy(this.parentByType, [this.relationParent = const {}]);

  final Map<String, String> parentByType;

  /// Hiérarchie des relations : sous-relation -> relation plus générale.
  final Map<String, String> relationParent;

  static const aviation = TypeHierarchy({
    'Airbus A320': 'Avion commercial',
    'Boeing 737': 'Avion commercial',
    'Avion commercial': 'Avion',
    'Avion cargo': 'Avion',
    'Avion privé': 'Avion',
    'Avion': 'Moyen de transport',
  }, {
    // Si un passager embarque sur un avion, cet avion le transporte.
    'Embarque sur': 'Transporte',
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

  /// Vrai si [candidate] est la même relation que [expected] ou l'une de ses
  /// sous-relations.
  bool isSameOrSubrelation(String candidate, String expected) {
    String? current = candidate;
    while (current != null) {
      if (current == expected) return true;
      current = relationParent[current];
    }
    return false;
  }

  /// Relations plus générales que [relation] (de la plus proche à la plus lointaine).
  List<String> relationAncestors(String relation) {
    final result = <String>[];
    String? current = relationParent[relation];
    while (current != null) {
      result.add(current);
      current = relationParent[current];
    }
    return result;
  }
}
