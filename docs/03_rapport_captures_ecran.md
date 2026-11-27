# Rapport de documentation visuelle — CampusBuddy

**Application :** CampusBuddy  
**Version :** 1.0.0+1  
**Date :** 27 novembre 2026  
**Résolution des captures :** 390 × 844 px (viewport logique d’un smartphone, rendu simulé en @3x)

---

## 1. Méthode de production des captures

Les captures sont produites directement depuis le rendu Flutter à l’aide de tests golden, afin de garantir qu’elles correspondent exactement au code livré :

```powershell
New-Item -ItemType Directory -Force screenshots
flutter test --update-goldens test/screenshots_test.dart
```

Le fichier `test/screenshots_test.dart` fixe la surface de test à `1170 × 2532` pixels physiques avec `devicePixelRatio = 3.0`, soit un viewport logique de **390 × 844** pixels (format smartphone). Les goldens Flutter enregistrent le rendu en pixels logiques : les fichiers PNG livrés font donc 390 × 844 px et correspondent exactement à ce que l’utilisateur voit à l’écran.

> Avantage : toute modification de l’UI peut être visualisée en régénérant les captures ; les images ne sont pas des maquettes externes mais le rendu réel de l’application.

---

## 2. Synthèse des écrans

| Fichier | Écran | Rôle principal |
|---|---|---|
| `01_accueil.png` | Accueil | Découverte, recherche, filtres et favoris |
| `02_planning.png` | Planning | Saisie et suivi des tâches personnelles |
| `03_profil.png` | Profil | Identité, préférences, services et thème |
| `04_detail_evenement.png` | Détail événement | Informations complètes et actions externes |

---

## 3. Écran 1 — Accueil

![Écran Accueil](../screenshots/01_accueil.png)

**Fonctionnalités visibles :**

- en-tête avec le logo local `Image.asset('assets/images/logo.png')` et le nom de l’application ;
- bouton cœur avec badge du nombre de favoris, permettant de n’afficher que les événements favoris ;
- bannière `Image.asset('assets/images/banner.png")` avec superposition `Stack` et dégradé ;
- champ de recherche `TextField` avec filtrage en temps réel sur le titre, le lieu et les tags ;
- grille `GridView.count` de quatre raccourcis (site, bibliothèque, cantine, services) ouvrant des URL via `url_launcher` ;
- groupe de boutons radio `RadioGroup<EventCategory?>` pour filtrer par catégorie ;
- liste défilante de cartes `EventCard` (image, pastille de catégorie, date, lieu, favori) ;
- gestes : appui simple pour ouvrir le détail, double appui / appui long / balayage pour basculer le favori avec animation d’un cœur.

---

## 4. Écran 2 — Planning

![Écran Planning](../screenshots/02_planning.png)

**Fonctionnalités visibles :**

- en-tête avec compteur de tâches restantes ;
- formulaire composé de deux `TextField` (intitulé et matière) ;
- sélection de priorité avec `RadioGroup<TaskPriority>` (Faible / Moyenne / Urgente) ;
- bouton `ElevatedButton.icon` « Ajouter au planning » ;
- liste `ListView.builder` de `TaskTile` avec `Checkbox`, date d’échéance et pastille de priorité ;
- interactions : `Checkbox.onChanged` pour terminer une tâche, double appui pour basculer l’état, balayage horizontal pour supprimer, appui long pour afficher un `SnackBar` d’information.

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
- mise en page responsive : une colonne sur mobile, deux colonnes sur écran large grâce à `LayoutBuilder`.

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

## 7. Conformité avec le cahier des charges

| Exigence | Preuve visuelle |
|---|---|
| Au moins trois écrans distincts | Quatre captures fournies |
| `StatelessWidget` et `StatefulWidget` | Cartes et en-têtes statiques ; écrans et tuiles à état |
| `Row`, `Column`, `Stack`, `Padding`, `Container` | Bannière, cartes, formulaire, profil |
| `TextField`, radio, checkbox, boutons | Captures 1, 2 et 3 |
| Gestes avancés | Animations de cœur, instructions du planning, avatar |
| `Image.asset`, icônes, thèmes | Logo, bannière, vignettes, avatar, plan, mode sombre |
| `ListView` / `GridView` | Liste d’événements, grille de raccourcis, liste de tâches |
| Navigation et passage de données | Écran de détail ouvert depuis une carte, retour avec favori |
| API plateforme | Boutons site, itinéraire, partage |
| UI responsive | Profil adaptatif et grille compacte |

---

## 8. Remarques

Les captures représentent l’état initial déterministe fourni par `MockData` (six événements, quatre tâches, profil « Camille Martin »). Les interactions qui modifient l’état (ajout de tâche, changement de thème, favoris) sont vérifiées dans `test/widget_test.dart` et ne sont pas figées dans les captures afin de conserver un point de référence stable.

La partie haute de l’écran d’accueil a été spécialement compactée pour ce format téléphone : barre de titre réduite, bannière de 124 px, recherche et raccourcis resserrés, filtres sur une seule ligne défilante. Deux cartes d’événements sont ainsi visibles dès l’ouverture, sans débordement de mise en page (`flutter test` sans exception de rendu).
