# Rapport de documentation visuelle — CampusBuddy

**Application :** CampusBuddy  
**Version :** 1.0.0+1  
**Date :** 3 décembre 2026  
**Résolutions des captures :** 390 × 844 px pour les écrans mobiles (viewport logique d’un smartphone, rendu simulé en @3x) et 1287 × 800 px pour les vues « écran large »

---

## 1. Méthode de production des captures

Les captures sont produites directement depuis le rendu Flutter à l’aide de tests golden, afin de garantir qu’elles correspondent exactement au code livré :

```powershell
New-Item -ItemType Directory -Force screenshots
flutter test --update-goldens test/screenshots_test.dart
```

Le fichier `test/screenshots_test.dart` fixe la surface de test à `1170 × 2532` pixels physiques avec `devicePixelRatio = 3.0`, soit un viewport logique de **390 × 844** pixels (format smartphone). Les goldens Flutter enregistrent le rendu en pixels logiques : les fichiers PNG livrés font donc 390 × 844 px et correspondent exactement à ce que l’utilisateur voit à l’écran. Deux captures utilisent une fenêtre de **1287 × 800** pixels pour vérifier la disposition sur écran large.

Les tests chargent les polices Roboto et Material Icons de Flutter (`test/test_fonts.dart`) afin que le texte des captures soit réellement lisible et non remplacé par la police de test. L’horloge de l’assistant est injectée à `2 décembre 2026 10:00` dans les captures, afin que les heures affichées dans les bulles soient reproductibles d’une exécution à l’autre. Les captures démarrent avec le compte étudiant `chaimaabessi@etudiant.univ.fr` connecté, via `CampusBuddyApp(initialUser: ...)`.

> Avantage : toute modification de l’UI peut être visualisée en régénérant les captures ; les images ne sont pas des maquettes externes mais le rendu réel de l’application.

---

## 2. Synthèse des écrans

| Fichier | Écran | Rôle principal |
|---|---|---|
| `01_accueil.png` | Accueil | Découverte, recherche, filtres et favoris |
| `02_planning.png` | Planning | Saisie des tâches personnelles, publications du groupe et progression |
| `03_profil.png` | Profil | Identité, préférences, services et thème |
| `04_detail_evenement.png` | Détail événement | Informations complètes et actions externes |
| `05_accueil_ecran_large.png` | Accueil (écran large) | Contenu centré, recherche/filtres alignés et événements en deux colonnes |
| `06_assistant_ia.png` | Assistant IA | Message d’accueil, contexte réel et suggestions |
| `07_assistant_reponse.png` | Assistant IA | Recherche culturelle et résultat ouvrant le détail |
| `08_assistant_ecran_large.png` | Assistant IA (écran large) | Conversation centrée et lisible sur grand écran |

---

## 3. Écran 1 — Accueil

![Écran Accueil](../screenshots/01_accueil.png)

**Fonctionnalités visibles :**

- en-tête avec le logo local `Image.asset('assets/images/logo.png')` et le nom de l’application ;
- bouton cœur avec badge du nombre de favoris, permettant de n’afficher que les événements favoris ;
- bannière `Image.asset('assets/images/banner.png')` avec superposition `Stack` et dégradé ;
- champ de recherche `TextField` avec filtrage en temps réel sur le titre, le lieu et les tags ;
- grille `GridView` de quatre raccourcis (site, bibliothèque, cantine, services) ouvrant des URL via `url_launcher` ;
- groupe de boutons radio `RadioGroup<EventCategory?>` pour filtrer par catégorie ;
- liste défilante de cartes `EventCard` (image, pastille de catégorie, date, lieu, favori) ;
- gestes : appui simple pour ouvrir le détail, double appui / appui long / balayage pour basculer le favori avec animation d’un cœur.

### 3.1 Accueil sur écran large

![Accueil sur écran large](../screenshots/05_accueil_ecran_large.png)

Sur une fenêtre de bureau, le contenu est centré et limité à **1 000 px** : les lignes de texte restent lisibles et les cartes ne sont plus étirées sur toute la largeur. La recherche et les filtres partagent une même ligne, tandis que les événements passent automatiquement en **deux colonnes** grâce à `LayoutBuilder` et `SliverGrid`. Le même code conserve la disposition compacte sur téléphone : une seule colonne, recherche et filtres empilés.

---

## 4. Écran 2 — Planning

![Écran Planning](../screenshots/02_planning.png)

**Fonctionnalités visibles :**

- en-tête avec compteur de tâches restantes et barre de progression ;
- formulaire composé de deux `TextField` (intitulé et matière), d’une échéance et d’une priorité ;
- sélection de priorité avec `RadioGroup<TaskPriority>` (Faible / Moyenne / Urgente) ;
- bouton `ElevatedButton.icon` « Ajouter au planning » ;
- liste `CustomScrollView` / `SliverList` de `TaskTile` avec `Checkbox`, date d’échéance, matière, priorité et badge de publication ;
- tâches personnelles de l’étudiant et publications destinées à son groupe (Groupe A) ; l’état coché d’une publication est propre à chaque étudiant ;
- interactions : `Checkbox.onChanged` pour terminer une tâche, double appui pour basculer l’état, balayage horizontal pour supprimer une tâche personnelle, appui long pour ouvrir l’éditeur.

---

## 5. Écran 3 — Profil

![Écran Profil](../screenshots/03_profil.png)

**Fonctionnalités visibles :**

- carte d’identité avec avatar `Image.asset`, nom, adresse e-mail, niveau et puces de centres d’intérêt ;
- avatar interactif : double appui et appui long affichent un retour immédiat ;
- formulaire « Informations personnelles » avec `TextField` et boutons radio de niveau ;
- `CheckboxListTile` pour sélectionner les centres d’intérêt ;
- interrupteur « Mode sombre » pilotant le `ThemeMode` global via `ValueNotifier` ;
- boutons « Enregistrer » et « Réinitialiser » avec `SnackBar` ;
- tuiles « Site officiel du campus » (`url_launcher`) et « Partager CampusBuddy » (`share_plus`) ;
- mise en page responsive : une colonne sur mobile, deux colonnes sur écran large grâce à `LayoutBuilder`, avec un contenu centré limité à 1 000 px.

---

## 6. Écran 4 — Détail d’un événement

![Écran Détail événement](../screenshots/04_detail_evenement.png)

**Fonctionnalités visibles :**

- image de l’événement en haut, avec bouton de retour et bouton favori superposés ;
- double appui sur l’image pour ajouter aux favoris, avec cœur animé ;
- pastille de catégorie, titre, date formatée en français et lieu ;
- section « À propos » avec description et puces de tags ;
- mini-plan local `Image.asset('assets/images/campus_map.png')` avec libellé du lieu ;
- actions : « Ouvrir le site de l’événement » (`url_launcher`), « Itinéraire » (`Google Maps` via `url_launcher`), « Partager » (`share_plus`) ;
- bouton de retour qui utilise `Navigator.pop` avec une copie mise à jour de `CampusEvent` (favori synchronisé avec l’accueil).

---

## 7. Assistant IA — CampusBuddy AI

![Assistant IA](../screenshots/06_assistant_ia.png)

**Fonctionnalités visibles :**

- en-tête dégradé avec icône, nom « CampusBuddy AI » et mention « Analyse locale · aucune donnée envoyée » ;
- message d’accueil qui annonce le nombre réel d’événements à venir et de tâches en cours ;
- cinq suggestions cliquables (« Événements culturels », « Événements cette semaine », « Événements pour mes intérêts », « Quelle tâche en premier ? », « Organise mes tâches ») ;
- bulle de l’assistant (avatar, texte, heure) nettement distincte de la bulle utilisateur ;
- champ de saisie situé en bas d’écran avec bouton d’envoi circulaire ;
- bouton de nouvelle conversation dans l’en-tête.

![Réponse de l’assistant](../screenshots/07_assistant_reponse.png)

La réponse à « Événements culturels » est construite à partir de `MockData` : titre, date courte et lieu réels, avec une vignette et une pastille de catégorie. Toucher le résultat ouvre la fiche détaillée existante via `Routes.eventDetail`.

![Assistant sur écran large](../screenshots/08_assistant_ecran_large.png)

Sur une fenêtre de bureau, la conversation est limitée à **900 px** de large et centrée : les lignes restent lisibles et les bulles ne s’étirent pas sur toute la largeur. Le champ de saisie utilise la même contrainte, avec la navigation conservée sous l’écran.

---

## 8. Conformité avec le cahier des charges

| Exigence | Preuve visuelle |
|---|---|
| Au moins trois écrans distincts | Huit captures fournies, dont l’assistant IA |
| `StatelessWidget` et `StatefulWidget` | Cartes, bulles et en-têtes statiques ; écrans et tuiles à état |
| `Row`, `Column`, `Stack`, `Padding`, `Container` | Bannière, cartes, bulles de chat, formulaire, profil |
| `TextField`, radio, checkbox, boutons | Captures 1, 2, 3 et 6 |
| Gestes avancés | Animations de cœur, instructions du planning, avatar, suggestions cliquables |
| `Image.asset`, icônes, thèmes | Logo, bannière, vignettes, avatar, plan, mode sombre |
| `ListView` / `GridView` | Liste d’événements, grille de raccourcis, liste de tâches, conversation |
| Navigation et passage de données | Écran de détail ouvert depuis une carte **et depuis l’assistant**, retour avec favori |
| Services | API plateforme + services IA local/backend |
| UI responsive | Accueil large en deux colonnes, profil adaptatif, conversation centrée |

---

## 9. Remarques

Les captures représentent l’état initial déterministe fourni par `MockData` avec le compte étudiant connecté : six événements, cinq tâches (quatre tâches personnelles et une publication enseignante pour le Groupe A), profil « Chaima Abessi ». Les interactions qui modifient l’état (ajout de tâche, changement de thème, favoris, changement de compte) sont vérifiées dans `test/widget_test.dart`, `test/session_flow_test.dart` et `test/campus_data_controller_test.dart` et ne sont pas figées dans les captures afin de conserver un point de référence stable.

La partie haute de l’écran d’accueil a été spécialement compactée pour ce format téléphone : barre de titre réduite, bannière de 124 px, recherche et raccourcis resserrés, filtres sur une seule ligne défilante. Deux cartes d’événements sont ainsi visibles dès l’ouverture, sans débordement de mise en page (`flutter test` sans exception de rendu).

La capture `05_accueil_ecran_large.png` documente la correction de la disposition sur écran large : le contenu est centré, la recherche et les filtres sont regroupés, et la grille d’événements profite de l’espace disponible sans étirement excessif.
