# AirGraph : mode d'emploi

Application pédagogique de manipulation des graphes conceptuels dans le domaine du transport aérien.

## Prérequis
- SDK Flutter récent (3.27 ou plus)
- Microsoft Edge ou Google Chrome
- Connexion Internet au premier lancement (téléchargement des paquets)

## Lancement
Dans un terminal ouvert dans le dossier `airgraph` :

    flutter create --platforms=web --project-name airgraph .
    flutter pub get
    flutter run -d edge

La première commande n'est nécessaire qu'une fois. Si elle crée `test/widget_test.dart`, supprimez ce fichier.

## Tests du moteur
    cd packages/airgraph_engine
    dart pub get
    dart test

## Écrans
| Écran | Rôle |
|---|---|
| Apprendre | sept leçons |
| Représentation | construire un graphe, enregistrer et restaurer |
| Projection | chercher un graphe dans un autre |
| Généralisation et spécialisation | transformer, joindre, simplifier |
| Traduction logique | formule en logique des prédicats |
| Raisonnement | déduction, résolution, abduction, induction |
| Exercices | questions corrigées |

## Organisation du code
- `lib/` : interface
- `packages/airgraph_engine/` : graphes, projection, logique, raisonnement

## Limites
- Hiérarchie de types et règles fixées dans le code.
- Les observations de l'induction sont prédéfinies.
- La projection ne vérifie pas que deux relations de même nom ont le même nombre d'arguments.
