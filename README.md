# RowMetrics

[![CI](https://github.com/sisram-fr/rowingmetrics/actions/workflows/ci.yml/badge.svg)](https://github.com/sisram-fr/rowingmetrics/actions/workflows/ci.yml)

**App Garmin Connect IQ pour le rameur d'intérieur — sans capteur ni connexion au rameur.**

RowMetrics détecte chaque coup d'aviron grâce à l'accéléromètre de la montre et enregistre
une séance « aviron en salle » dans Garmin Connect, avec cadence, total de coups et coups par tour.
Conçue pour la Descent Mk3i, elle tourne aussi sur d'autres montres récentes (fēnix, epix,
Forerunner, Venu, vívoactive).

<p align="center">
  <img src="store/screenshot-fr-descentmk351mm.png" alt="RowMetrics sur une Descent Mk3 51 mm" width="280">
</p>

## Fonctionnalités

- **Cadence** (coups/min) en grand, mise à jour à chaque coup
- **Temps** d'entraînement, **fréquence cardiaque** colorée selon la zone, **calories**
- **Total de coups** et **cadence moyenne** (temps de repos exclus)
- **Tours** manuels (bouton BACK), avec le nombre de coups par tour dans le fichier FIT
- Séance enregistrée comme *aviron en salle* ou *cardio* (au choix) et synchronisée avec Garmin Connect
- Réglage de **sensibilité de détection** (Faible / Normale / Élevée)
- Interface en **français** et en **anglais** (selon la langue de la montre)

> Sans connexion au rameur, la distance, l'allure aux 500 m et la puissance ne sont pas disponibles.

## Pourquoi une app d'activité ?

Les montres Garmin ne transmettent pas leur nombre de coups d'aviron aux apps Connect IQ
(`Activity.Info` n'a pas de champ pour l'aviron, et `currentCadence` reste vide pendant
l'activité Rameur sur la Mk3i). Un simple champ de données ne peut donc pas les afficher.
RowMetrics est une **watch-app** : elle lit elle-même l'accéléromètre (25 mesures/s),
détecte les coups et enregistre sa propre séance.

| Donnée | Source |
|---|---|
| Coups/min | `StrokeDetector` : moyenne des 4 derniers intervalles entre coups |
| Coups totaux (et coups par tour dans le FIT) | `StrokeDetector`, comptés seulement pendant l'enregistrement |
| Cadence moyenne | moyenne des secondes enregistrées où l'on rame (repos exclus) |
| FC (couleur selon la zone), kcal, temps | séance `ActivityRecording` + zones FC du profil |

### Détection des coups (`source/StrokeDetector.mc`)

1. Chaque axe est filtré : passe-bas ~4 Hz, puis la gravité est retirée (moyenne lente ~0,15 Hz).
2. On suit l'axe qui bouge le plus : celui du va-et-vient des mains, quelle que soit
   l'orientation de la montre.
3. Un coup = passage sous −seuil puis au-dessus de +seuil, au moins 1 s après le précédent.
   Le seuil s'adapte à l'amplitude du geste.
4. Un mouvement isolé ne compte pas : un coup n'est validé que si un autre suit dans les 6 s.

Un prototype Python de l'algorithme a été testé sur des signaux simulés (18 à 40 coups/min,
orientations et amplitudes variées, repos, gestes parasites) : au plus 1 coup d'écart sur 2 min,
aucun faux coup au repos. **Il reste à le valider sur de vraies séances.**

## Utilisation sur la montre

| Bouton | Avant le départ | Pendant la séance | En pause |
|---|---|---|---|
| START | démarrer | pause + menu | reprendre |
| BACK | quitter l'app | nouveau tour | menu |
| MENU (appui long UP) | type de séance | — | — |

Menu de pause : **Reprendre**, **Enregistrer** (sauvegarde puis ferme l'app),
**Supprimer** (avec confirmation). Si l'app est fermée en cours de séance, la séance est enregistrée.

Si le compte de coups est faux, régler **Sensibilité de détection**
(Garmin Connect → Appareils → Apps Connect IQ → RowMetrics → Paramètres) :
- trop de coups (gestes parasites comptés) → `Faible` ;
- coups manqués (geste ample mais lent, montre serrée) → `Élevée`.

### Type de séance

Au premier lancement, l'app demande le type de séance. Il est affiché ensuite sur l'écran
de départ et se change avant le départ avec **MENU** (appui long sur UP), ou dans les paramètres :

- **Aviron en salle** (par défaut) : la séance apparaît comme *Indoor Rowing* dans Garmin Connect.
  Mais la montre lance alors **sa propre détection des coups** en parallèle, et Garmin Connect
  affiche ses valeurs (coups totaux, cadence moyenne, graphique de cadence) à la place de celles
  de RowMetrics. Sur les firmwares récents (19.23 et après), ce comptage est souvent faux.
  Les valeurs de RowMetrics restent dans la séance, dans les champs de l'app (graphique bleu).
- **Cardio** : la montre ne compte rien de son côté ; seules les valeurs de RowMetrics sont enregistrées.
  La séance n'apparaît plus comme de l'aviron (le type peut être changé dans Garmin Connect).

## Structure du projet

```
source/
  RowingApp.mc        point d'entrée de l'app
  RowingView.mc       écran de séance (mise en page adaptée à chaque montre)
  RowingDelegate.mc   boutons et menu de pause
  RowingSession.mc    enregistrement de la séance, tours, champs FIT
  StrokeDetector.mc   détection des coups à partir de l'accéléromètre
resources/            chaînes (anglais), icône, paramètres, champs FIT
resources-fre/        chaînes en français
store/                descriptions, icônes, images et captures pour le Connect IQ Store
manifest.xml          montres ciblées, permissions, langues
monkey.jungle         configuration de compilation
```

## Développement

### Prérequis (Windows, macOS ou Linux)

1. **SDK Manager Connect IQ** : https://developer.garmin.com/connect-iq/sdk/ —
   télécharger le dernier SDK et les profils des montres listées dans `manifest.xml`.
2. **VS Code** avec l'extension **Monkey C** (Garmin).
3. Une **clé développeur** : palette de commandes → `Monkey C: Generate a Developer Key`,
   puis renseigner son chemin dans le réglage VS Code `monkeyC.developerKeyPath`.

> ⚠️ La clé développeur (`developer_key`) n'est **pas versionnée** (voir `.gitignore`).
> Gardez-en une copie de sauvegarde : les mises à jour publiées sur le Store doivent être
> signées avec la même clé que la première version.

### Compiler et tester

- **Simulateur** : `F5` (ou `Monkey C: Run`), puis choisir par ex. `descentmk351mm`.
  Le simulateur ne peut pas imiter un geste de rameur : il sert à vérifier l'affichage,
  les boutons et les menus.
- **En ligne de commande** :
  ```
  monkeyc -f monkey.jungle -d descentmk351mm -o bin/RowMetrics.prg -y developer_key
  ```
- **Sur la montre** : brancher la montre en USB et copier `bin/RowMetrics.prg` dans
  `GARMIN\APPS\`. RowMetrics apparaît ensuite dans la liste des activités.
  Faire une séance en comptant ses coups, avec des changements de cadence, une pause
  et quelques gestes parasites, puis comparer avec le total affiché.

### Publier sur le Connect IQ Store

1. Générer le paquet pour toutes les montres du manifest :
   ```
   monkeyc -e -r -f monkey.jungle -o bin/RowMetrics.iq -y developer_key
   ```
   (ou `Monkey C: Export Project` dans VS Code).
2. Le déposer sur https://apps.garmin.com/developer (**Upload an App**), éventuellement
   d'abord en **Beta App** pour le tester via Garmin Connect.
3. Remplir la fiche avec le contenu de `store/` (descriptions, icônes, image principale, captures).

## Langues

La langue suit celle réglée sur la montre :
- `resources/strings/strings.xml` : anglais, utilisé par défaut pour toute langue sans traduction ;
- `resources-fre/strings/strings.xml` : français.

Pour ajouter une langue : copier le fichier anglais dans `resources-<code>/strings/`
(par ex. `resources-deu`, `resources-spa`, `resources-ita`), le traduire, et ajouter
`<iq:language><code></iq:language>` dans `manifest.xml`.

## Montres compatibles

`manifest.xml` cible les montres à écran rond capables de lire l'accéléromètre en continu
(Connect IQ 5 ou plus) :

- **Descent** Mk3 (43/51 mm), G2
- **fēnix** 7 / 7S / 7X (et Pro, Pro sans Wi-Fi), 8 (43/47 mm, Pro, Solar 47/51 mm), fēnix E,
  9 (43/47 mm, Pro 43/47/51 mm, Pro Solar 47/51 mm)
- **epix** 2, 2 Pro (42/47/51 mm) ; **enduro** 3 / 4 ; **MARQ** 2 / 2 Aviator / 3
- **Forerunner** 165 / 165 Music, 170 / 170 Music, 255 / 255S (et Music), 265 / 265S,
  570 (42/47 mm), 70, 955, 965, 970
- **Venu** 2 / 2 Plus / 2S, 3 / 3S, 4 (41/45 mm) ; **vívoactive** 5 / 6
- **Instinct** 3 AMOLED (45/50 mm), Instinct Crossover AMOLED ; **D2** Mach 1 / Mach 2 / Mach 2 Pro / Air X10

Les montres Connect IQ 3.x (fēnix 6, Enduro, MARQ 1re génération, Descent Mk2, Instinct 2,
Forerunner 945 LTE / 55) ne sont pas supportées : leur machine virtuelle limite une méthode à
9 paramètres, et `RowingView.drawRow` en prend 10.


## License

Apache License 2.0 — see [LICENSE](LICENSE). Copyright 2026 sqidram.
The name RowMetrics and its logo are not covered by this license (see NOTICE.md).
See also [NOTICE.md](NOTICE.md), [THIRD-PARTY-LICENSES.md](THIRD-PARTY-LICENSES.md) and the [changelog](CHANGELOG.md).

Garmin, Connect IQ, Descent, fēnix, epix, Forerunner and the other watch names are trademarks of Garmin Ltd. or its subsidiaries. This project is independent and is not affiliated with or endorsed by Garmin.
