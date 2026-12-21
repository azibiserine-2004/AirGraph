import 'package:airgraph/app_theme.dart';
import 'package:airgraph/screens/projection_screen.dart';
import 'package:airgraph/screens/representation_screen.dart';
import 'package:airgraph/screens/exercises_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('l écran Représentation affiche son bouton de validation', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(child: RepresentationScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vérifier le domaine aérien'), findsOneWidget);
  });

  testWidgets('l écran Projection affiche les actions JSON', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(child: ProjectionScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Exporter la recherche JSON'), findsOneWidget);
    expect(find.text('Importer la recherche JSON'), findsOneWidget);
  });

  testWidgets('l exercice propose une construction guidée', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(child: ExercisesScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Construire un graphe'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('open-construction')));
    await tester.tap(find.byKey(const ValueKey('open-construction')));
    await tester.pumpAndSettle();
    expect(find.text('Représenter une phrase.'), findsOneWidget);
    expect(find.text('Vérifier la construction'), findsOneWidget);
  });

  testWidgets('Représentation valide un graphe vide', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(child: RepresentationScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Valider'));
    await tester.tap(find.text('Valider'));
    await tester.pumpAndSettle();
    expect(find.text('À vérifier'), findsOneWidget);
  });

  testWidgets('Projection ouvre l’import JSON', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(child: ProjectionScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Importer la recherche JSON'));
    await tester.tap(find.text('Importer la recherche JSON'));
    await tester.pumpAndSettle();
    expect(
      find.text('Importer la recherche JSON'),
      findsWidgets,
    );
  });

  testWidgets('Projection refuse un fait vide', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(child: ProjectionScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Ajouter ce fait aux connaissances'));
    await tester.tap(find.text('Ajouter ce fait aux connaissances'));
    await tester.pumpAndSettle();
    expect(find.text('Fait refusé'), findsOneWidget);
  });
}
