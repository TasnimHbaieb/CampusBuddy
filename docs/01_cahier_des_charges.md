# Cahier des charges — CampusBuddy

**Projet :** CampusBuddy, compagnon mobile pour les étudiants du campus  
**Type d’activité :** travail en binôme  
**Durée :** 3 semaines  
**Version :** 1.0 — 27 novembre 2026

---

## 1. Présentation générale du projet

CampusBuddy est une application Flutter multiplateforme (Android / iOS / Web / Windows) qui regroupe, dans une seule interface, les informations et les services utiles à la vie étudiante :

- découverte des **événements du campus** (ateliers, conférences, sport, vie associative) ;
- recherche et filtrage de ces événements par mot-clé, catégorie et favoris ;
- consultation d’une **fiche détaillée** avec date, lieu, description, tags, mini-plan et actions externes ;
- gestion d’un **planning personnel** de tâches avec priorités et état « terminé » ;
- gestion d’un **profil étudiant** (identité, niveau, centres d’intérêt, thème clair/sombre).

### Valeur ajoutée

La valeur ajoutée réside dans la centralisation d’informations habituellement dispersées (site du campus, réseaux sociaux d’associations, messagerie, notes personnelles) et dans la transformation de ces informations en actions directes : ouvrir un site, lancer un itinéraire, partager un événement ou basculer en mode sombre. L’application privilégie une interaction tactile rapide (appui, double appui, appui long, balayage) avec un retour immédiat.

### Domaine fonctionnel

| Domaine | Contenu |
|---|---|
| Événementiel étudiant | Annuaire d’événements, catégories, favoris, recherche |
| Productivité personnelle | Tâches, matières, échéances, priorités |
| Services campus | Liens vers site, bibliothèque, cantine, services, cartes |
| Préférences utilisateur | Profil, thème, centres d’intérêt |

---

## 2. Problématique et solution proposée

### Problématique

Les étudiants reçoivent les informations du campus via plusieurs canaux hétérogènes. Il en résulte :

1. une perte de temps pour retrouver un événement ou un service ;
2. une absence de vue unifiée entre les activités du campus et les échéances personnelles ;
3. des interactions rarement optimisées pour le mobile (pas de gestes rapides, pas de retour tactile) ;
4. une dépendance à une connexion réseau pour des données qui pourraient être embarquées localement.

### Solution proposée

Une application Flutter structurée en un seul package repose sur :

- **trois écrans principaux** dans une coque à onglets (Accueil, Planning, Profil) plus un **quatrième écran de détail** ouvert en navigation ;
- une **séparation modulaire** : `models/`, `data/`, `theme/`, `services/`, `widgets/`, `screens/`, `utils/` ;
- une **gestion d’état locale réactive** avec `setState` et un `ValueNotifier<ThemeMode>` partagé par un `InheritedWidget` ;
- une **navigation explicite** par routes nommées (`/`, `/event-detail`) avec passage d’un modèle complexe `CampusEvent` en argument de constructeur et retour d’une copie mise à jour via `Navigator.pop` ;
- des **données locales déterministes** (`MockData`) permettant un fonctionnement hors ligne et des captures d’écran reproductibles ;
- des **plugins plateforme** `url_launcher` et `share_plus` pour prolonger l’application au-delà de l’état local.

### Architecture technique envisagée

```mermaid
flowchart TB
    A[main.dart<br/>CampusBuddyApp] --> B[ThemeModeScope + ValueListenableBuilder<br/>thème réactif]
    A --> C[AppRouter<br/>routes nommées]
    C --> D[MainShell<br/>NavigationBar + IndexedStack]
    D --> E[HomeScreen]
    D --> F[PlannerScreen]
    D --> G[ProfileScreen]
    C --> H[EventDetailScreen]
    E -->|Navigator.pushNamed / event| H
    H -->|Navigator.pop / event mis à jour| E
    E --> I[EventCard / QuickActionCard<br/>gestes + Image.asset]
    F --> J[TaskTile<br/>Checkbox + balayage]
    G --> K[PlatformServices<br/>url_launcher / share_plus]
    H --> K
    E --> L[(MockData + models)]
    F --> L
    G --> L
```

---

## 3. Utilisateurs cibles (personas)

### Persona 1 — Léa, étudiante de Licence 2 (18 ans)

- **Contexte :** arrive sur le campus le matin, veut savoir ce qui se passe aujourd’hui.
- **Besoins :** voir rapidement les événements à venir, filtrer par catégorie, trouver le lieu.
- **Usage :** écran Accueil, recherche « IA », double appui sur une carte pour la mettre en favori, bouton « Itinéraire ».

### Persona 2 — Karim, étudiant en Master 1 (22 ans)

- **Contexte :** prépare un rendu et trois examens ; jongle avec les dates.
- **Besoins :** noter ses tâches, distinguer les urgences, cocher ce qui est terminé.
- **Usage :** écran Planning, saisie de tâche, choix de la priorité par boutons radio, balayage pour supprimer une tâche.

### Persona 3 — Sophie, étudiante internationale (20 ans)

- **Contexte :** découvre un nouveau campus et cherche les services.
- **Besoins :** identifier les associations, accéder à la bibliothèque et au restaurant universitaire, partager une information.
- **Usage :** écran Profil (centres d’intérêt), grille de raccourcis de l’accueil, partage natif.

### Persona 4 — Un enseignant encadrant

- **Contexte :** doit évaluer la maîtrise des concepts Flutter.
- **Besoins :** lire un code organisé, retrouver les preuves de gestion d’état, de gestes et de navigation.
- **Usage :** dépôt GitHub, tests automatisés, captures d’écran, rapports.

---

## 4. Exigences fonctionnelles

### 4.1 Fonctions prioritaires (P0)

| ID | Fonction | Description |
|---|---|---|
| F-01 | Afficher les événements | Liste défilante (`SliverList`/`ListView`) de cartes avec image, catégorie, date et lieu |
| F-02 | Rechercher | `TextField` filtrant par titre, lieu ou tag en temps réel |
| F-03 | Filtrer | Boutons radio « Tous / Études / Sport / Culture / Social » et bascule favoris |
| F-04 | Ouvrir le détail | `Navigator.pushNamed` avec l’objet `CampusEvent` en argument |
| F-05 | Revenir avec données | `Navigator.pop` retourne un `CampusEvent` dont le champ `isFavorite` est mis à jour |
| F-06 | Gérer le planning | Ajout de tâches, priorité radio, `Checkbox`, suppression par balayage |
| F-07 | Éditer le profil | `TextField`, boutons radio de niveau, `CheckboxListTile` d’intérêts, enregistrement |

### 4.2 Fonctions importantes (P1)

| ID | Fonction | Description |
|---|---|---|
| F-08 | Gestes avancés | Appui simple (ouvrir), double appui (favori + cœur animé), appui long (favori / information), balayage horizontal (favori ou suppression) |
| F-09 | Services externes | Ouverture d’URL (`url_launcher`), itinéraire Google Maps, partage natif (`share_plus`) |
| F-10 | Thème réactif | Mode clair / sombre via `ValueNotifier` + `ValueListenableBuilder` |
| F-11 | Ressources locales | `Image.asset` (bannière, logo, vignettes, avatar, plan) et icôles Material |
| F-12 | Retour utilisateur | `SnackBar`, `HapticFeedback`, animations d’opacité et de translation |

### 4.3 Fonctions facultatives (P2)

| ID | Fonction | Description |
|---|---|---|
| F-13 | Persistance | Sérialisation `toMap`/`fromMap` prête pour `shared_preferences` ou une API |
| F-14 | Responsive | `LayoutBuilder` sur le profil et l’accueil, contenu centré limité à 1 000 px, événements en deux colonnes sur écran large, `GridView` à hauteur fixe pour les raccourcis |

### 4.4 Modèles de données

```mermaid
classDiagram
    class CampusEvent {
      +String id
      +String title
      +String description
      +EventCategory category
      +DateTime start
      +String location
      +String imageAsset
      +String? url
      +List~String~ tags
      +bool isFavorite
      +copyWith()
      +toMap() / fromMap()
    }
    class StudyTask {
      +String id
      +String title
      +String course
      +DateTime due
      +TaskPriority priority
      +bool isDone
      +copyWith()
    }
    class StudentProfile {
      +String name
      +String email
      +String level
      +List~String~ interests
      +String avatarAsset
      +copyWith()
    }
    class QuickAction {
      +String label
      +IconData icon
      +String url
    }
    CampusEvent --> EventCategory
    StudyTask --> TaskPriority
```

### 4.5 Interactions à mettre en œuvre

| Widget | Événement | Comportement |
|---|---|---|
| `TextField` | `onChanged` | Filtrage instantané des événements |
| `Radio<T>` / `RadioGroup<T>` | `onChanged` | Choix de catégorie, priorité, niveau |
| `Checkbox` / `CheckboxListTile` | `onChanged` | Tâche terminée, centre d’intérêt |
| `ElevatedButton` / `TextButton` | `onPressed` | Ajout, enregistrement, réinitialisation, actions externes |
| `InkWell` | `onTap` | Carte événement, raccourci, avatar |
| `GestureDetector` | `onDoubleTap`, `onLongPress`, `onHorizontalDragEnd` | Favori, information, balayage |

---

## 5. Structure de l’application et navigation

### 5.1 Arborescence du dépôt

```text
CampusBuddy/
├── assets/images/          # PNG générés localement (logo, bannière, vignettes, avatar, plan)
├── docs/                   # cahier des charges et rapports
├── lib/
│   ├── main.dart           # racine, thème réactif
│   ├── routes.dart         # routes nommées et fabrique de routes
│   ├── data/mock_data.dart
│   ├── models/             # campus_event, event_category, study_task, student_profile
│   ├── screens/            # home, planner, profile, event_detail, main_shell
│   ├── services/           # platform_services (url_launcher, share_plus)
│   ├── theme/              # app_theme (Material 3, clair/sombre)
│   ├── utils/              # format (dates françaises)
│   └── widgets/            # event_card, task_tile, quick_action_card, etc.
├── screenshots/            # captures générées par tests golden
├── test/                   # tests widget et captures
├── tools/generate_assets.py
└── pubspec.yaml
```

### 5.2 Schéma de navigation

```mermaid
flowchart LR
    START((Démarrage)) --> H[/ Accueil /]
    H -->|onglet Planning| P[/ Planning /]
    H -->|onglet Profil| R[/ Profil /]
    H -->|tap carte : Navigator.pushNamed '/event-detail' (CampusEvent)| D[/ Détail événement /]
    D -->|Navigator.pop CampusEvent modifié| H
    D -->|url_launcher| WEB[(Site / Google Maps)]
    D -->|share_plus| SHARE[(Partage natif)]
    H -->|GridView raccourcis| WEB
    R -->|url_launcher / share_plus| WEB
    R -->|ValueNotifier| THEME[(ThemeMode clair/sombre)]
    P -->|setState| TASK[(List<StudyTask>)]
```

### 5.3 Flux de transmission des données

1. `MockData.events` → `HomeScreen` (copie locale `_events`) → `EventCard` (modèle immutable).
2. `EventCard.onOpen` → `Navigator.pushNamed(..., arguments: event)` → `AppRouter` → `EventDetailScreen(event: arguments)`.
3. `EventDetailScreen` → `Navigator.pop(context, event.copyWith(isFavorite: ...))` → `HomeScreen._replaceEvent` → `setState`.
4. `PlannerScreen` → `TaskTile` → callbacks `onToggle` / `onDelete` → `setState` du parent.
5. `ProfileScreen` → `ThemeModeScope.notifier.value` → `ValueListenableBuilder` dans `CampusBuddyApp` → `MaterialApp.themeMode`.

---

## 6. Contraintes techniques et qualité

- Dart 3.13 / Flutter 3.47, Material 3, `flutter analyze` sans avertissement.
- Aucune dépendance d’état externe : `setState`, `ValueNotifier` et `InheritedWidget` suffisent.
- Données locales déterministes pour garantir des captures reproductibles.
- Tests automatisés : navigation, navigation avec retour de données, ajout de tâche, captures golden.
- Accessibilité : tooltips sur les icônes, libellés de champs, tailles tactiles Material, contraste du thème.
- Responsive : contenu centré limité à 1 000 px, accueil en une ou deux colonnes d’événements, profil en une ou deux colonnes, `LayoutBuilder`, `GridView`, `Wrap`, `SafeArea`.

---

## 7. Limites connues

- Les données sont locales : aucune synchronisation serveur (les hooks `toMap`/`fromMap` sont prêts).
- L’ouverture des liens et le partage nécessitent une plateforme réelle ; en test widget, seuls les retours booléens sont vérifiés.
- Le mode sombre est appliqué à toute l’application mais n’est pas persisté entre deux lancements (persistance possible via `shared_preferences` en P2).
