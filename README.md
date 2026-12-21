# AirGraph : mode d'emploi

Application pédagogique de manipulation des graphes conceptuels dans le domaine du transport aérien (module RCR).

## Prérequis
- SDK Flutter récent (3.24 ou plus), avec le support web activé
- Microsoft Edge ou Google Chrome
- Connexion Internet au premier lancement (téléchargement des paquets)

## Lancement
Dans un terminal ouvert dans le dossier `airgraph` (celui qui contient `pubspec.yaml`) :

    flutter pub get
    flutter run -d edge

Si le dossier `web` est absent, lancez d'abord une fois :

    flutter create --platforms=web --project-name airgraph .

Si cette commande crée `test/widget_test.dart`, supprimez ce fichier.

## Tests du moteur
    cd packages/airgraph_engine
    dart pub get
    dart test

## Écrans
| Écran | Rôle | Notion du cours |
|---|---|---|
| Accueil | présentation et accès aux sections | |
| Apprendre | sept leçons | bases des graphes conceptuels |
| Représentation | construire un graphe, enregistrer et restaurer ; le domaine aérien est vérifié | concepts, relations, arcs numérotés |
| Projection | chercher Q dans K, journal de recherche, toutes les projections, vérification par déduction logique, apprentissage d'un fait | projection, lien projection ⇔ déduction |
| Généralisation et spécialisation | généraliser, spécialiser, joindre (simple ou par restriction), simplifier, annuler, historique | opérations sur les graphes |
| Traduction logique | graphe → formule avec lecture pas à pas, et formule → graphe | logique des prédicats |
| Raisonnement | base de connaissances (faits, règles, propositions modifiables), déduction, résolution, abduction, induction à partir de cas saisis | raisonnement |
| Exercices | 15 questions corrigées | évaluation |

## Base de connaissances
La base est partagée entre **Projection** (graphe de connaissances) et **Raisonnement** (faits, règles, propositions) et sauvegardée dans le navigateur :
- apprendre un fait dans Projection l'ajoute au graphe de connaissances ;
- les faits déduits ou supposés dans Raisonnement sont inscrits dans ce graphe (`[Vol] –Subit→ [Événement : Retard]`) ;
- « Lire les faits du graphe de connaissances » fait le chemin inverse.

## Exemples à essayer
1. **Projection** : Recherche « Passager transporté par Airbus A320 », Connaissances « Passager réserve Billet » → non. Dans « Apprendre un fait », ajoutez « Passager transporté par Airbus A320 », revérifiez → oui, et la déduction logique concorde.
2. **Hiérarchie des relations** : une relation `Embarque sur` est une sous-relation de `Transporte`.
3. **Raisonnement** : cochez M, Déduction, « Apprendre ces faits » ; Résolution : C est prouvé ; Abduction de C : M ou T ; Induction : ajoutez le cas négatif {M} pour réfuter M → R.
4. **Traduction logique** : « Construire le graphe » à partir de `∃x, y (Passager(x) ∧ Avion(y) ∧ Transporte(x, y))`.

## Limites connues
Le raisonnement est propositionnel (les règles n'ont pas de variables) ; il n'y a ni négation ni contextes dans les graphes ; la hiérarchie des types et des relations est fixe.

## Vérification de la projection
La projection vérifie strictement le nom des relations, leur nombre d'arguments et l'ordre des arguments. Elle accepte un sous-type lorsque la hiérarchie le permet, mais ne fusionne jamais des concepts génériques (`*`) lors d'une jointure.
