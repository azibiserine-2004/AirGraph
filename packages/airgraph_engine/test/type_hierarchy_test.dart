import 'package:airgraph_engine/airgraph_engine.dart';
import 'package:test/test.dart';

void main() {
  const hierarchy = TypeHierarchy.aviation;

  test('calcule toute la chaîne de généralisation', () {
    expect(hierarchy.ancestors('Airbus A320'), [
      'Avion commercial',
      'Avion',
      'Moyen de transport',
    ]);
    expect(hierarchy.ancestors('Boeing 737'), [
      'Avion commercial',
      'Avion',
      'Moyen de transport',
    ]);
  });

  test('retourne les spécialisations directes', () {
    expect(hierarchy.children('Avion').toSet(), {
      'Avion commercial',
      'Avion cargo',
      'Avion privé',
    });
    expect(hierarchy.children('Avion commercial').toSet(), {
      'Airbus A320',
      'Boeing 737',
    });
  });

  test('reconnaît un sous-type transitif', () {
    expect(hierarchy.isSameOrSubtype('Airbus A320', 'Avion'), isTrue);
    expect(
      hierarchy.isSameOrSubtype('Airbus A320', 'Moyen de transport'),
      isTrue,
    );
    expect(hierarchy.isSameOrSubtype('Avion', 'Airbus A320'), isFalse);
  });
}
