# CampusBuddy

Application mobile Flutter « compagnon de campus » : trois espaces (administration, enseignant, étudiant), événements, planning, profil, services du campus et assistant IA local.

## 🎯 Objectif

Regrouper dans une seule application les informations et les actions utiles à la vie étudiante : découvrir un événement, le retrouver sur une carte, le partager, suivre ses échéances et accéder aux services du campus.

## ✨ Fonctionnalités

- **Sessions et droits** : connexion e-mail/mot de passe avec validation, trois comptes fictifs, redirection par rôle, déconnexion sans retour arrière et permissions centralisées dans `PermissionService`.
- **Accueil** : recherche instantanée, filtres par catégorie, favoris, grille de raccourcis, liste défilante d’événements.
- **Détail événement** : date, lieu, description, tags, mini-plan, ouverture de site, itinéraire Google Maps, partage natif.
- **Planning** : ajout de tâches personnelles, priorités radio, checkbox, suppression par balayage, double appui pour terminer ; publications de l’enseignant visibles par groupe et cochables individuellement par chaque étudiant.
- **Administration** : création/modification/suppression d’événements, ajout et gestion des comptes étudiants/enseignants, activation et désactivation.
- **Espace enseignant** : publication de tâches pour un groupe, modification et suppression limitées à ses propres publications.
- **Profil** : formulaire, niveaux radio, centres d’intérêt, mode sombre global, liens et partage.
- **CampusBuddy AI** : assistant conversationnel (onglet dédié ou entrée depuis l’accueil/planning) qui interroge les événements, les tâches, les centres d’intérêt et les raccourcis réels ; recherche en langage naturel, explication des priorités et proposition de créneaux appliquables explicitement.
- **Gestes** : appui simple, double appui, appui long, balayage horizontal avec retour haptique et animations.
- **Thème** : Material 3 clair / sombre piloté par un `ValueNotifier` partagé.
- **Responsive** : contenu centré (largeur maximale de 1 000 px), événements en deux colonnes sur écran large, `LayoutBuilder`, `GridView`, `Wrap`, `SafeArea`.

## 📁 Structure du code

```text
lib/
├── main.dart                 # racine, session initiale, thème réactif
├── routes.dart               # routes nommées (/login, /, /event-detail, /event-editor, /ai-assistant)
├── data/mock_data.dart       # comptes fictifs, événements, tâches et profil déterministes
├── models/                   # CampusEvent, EventCategory, StudyTask, StudentProfile, UserAccount, AiMessage/AiResponse/AiPlan
├── screens/                  # Login, MainShell, Home, Admin, TeacherTasks, Planner, Profile, EventDetail, AiAssistant
├── services/                 # authentification, permissions, url_launcher, share_plus, moteur IA local/backend
├── state/                    # CampusDataController + CampusDataScope (session et état partagés)
├── theme/                    # thèmes Material 3
├── utils/                    # formatage des dates en français
└── widgets/                  # EventCard, TaskTile, SessionHeader, éditeurs, AiChatBubble, etc.
```

Les ressources graphiques sont générées localement par `tools/generate_assets.py` (PNG sans dépendance externe) et déclarées dans `pubspec.yaml`.

## 🚀 Lancement

```powershell
flutter pub get
flutter run              # Windows, Chrome, Edge ou appareil Android connecté
flutter analyze
flutter test
flutter build apk --release
flutter build windows --release
```

La suite compte **74 tests** (unitaires, widgets, parcours de session et 8 captures golden). Pour régénérer les captures d’écran :

```powershell
flutter test --update-goldens test/screenshots_test.dart
```

### 🔐 Sessions de démonstration

L’application démarre sur l’écran de connexion. Trois comptes fictifs sont proposés, avec le mot de passe commun `campus2026` :

| Rôle | Adresse e-mail | Accès principal |
|---|---|---|
| Administration | `tasnimhbaieb@campus.fr` | Événements et comptes |
| Enseignant | `sirinejmal@campus.fr` | Publications pour le Groupe A |
| Étudiant | `chaimaabessi@etudiant.univ.fr` | Événements, planning, profil |

Les droits sont centralisés dans `lib/services/permission_service.dart`. Les données restent dans `CampusDataController` : une publication créée par l’enseignant est visible par l’étudiant après déconnexion/reconnexion, sans API ni base de données. La session elle-même n’est pas persistée après fermeture de l’application.

Le détail des règles, de la matrice des droits et des tests est disponible dans [`docs/05_sessions_et_droits.md`](docs/05_sessions_et_droits.md).

### 🤖 CampusBuddy AI

Par défaut, l’assistant utilise un **moteur local déterministe** : aucune clé, aucun appel réseau, réponses calculées à partir des données de l’application. Pour brancher un backend LLM (la clé du modèle reste côté serveur) :

```powershell
flutter run --dart-define=CAMPUS_AI_ENDPOINT=https://exemple.fr/api/chat
```

Le contrat JSON attendu, les données transmises et les points de configuration sont décrits dans [`docs/04_campus_buddy_ai.md`](docs/04_campus_buddy_ai.md).

## 📚 Livrables

| Livrable | Fichier |
|---|---|
| Cahier des charges et architecture | [`docs/01_cahier_des_charges.md`](docs/01_cahier_des_charges.md) |
| Rapport d’intégration de l’IA | [`docs/02_rapport_integration_ia.md`](docs/02_rapport_integration_ia.md) |
| Rapport de captures d’écran | [`docs/03_rapport_captures_ecran.md`](docs/03_rapport_captures_ecran.md) |
| **Dossier technique CampusBuddy AI** | [`docs/04_campus_buddy_ai.md`](docs/04_campus_buddy_ai.md) |
| **Sessions, rôles et droits** | [`docs/05_sessions_et_droits.md`](docs/05_sessions_et_droits.md) |
| Captures générées | [`screenshots/`](screenshots/) |
| Tests automatisés | [`test/`](test/) |

## 🔗 Dépôt GitHub

Le dépôt public sera disponible à l’adresse : `https://github.com/<utilisateur>/CampusBuddy.git`

> Le nom d’utilisateur doit être remplacé par celui du compte GitHub du binôme lors de la publication. L’historique des commits local est déjà organisé en étapes logiques (initialisation, modèle, écrans, gestes, services, documentation, tests).

## 🧑‍🤝‍🧑 Répartition suggérée du travail en binôme

| Membre | Responsabilités |
|---|---|
| Membre A | Architecture, modèles, données, écran Accueil, navigation |
| Membre B | Écrans Planning et Profil, gestes avancés, services plateforme, documentation |
| Commun | Revue de code, tests, captures d’écran, préparation de la soutenance |

## 🛠️ Technologies

Flutter 3.47 · Dart 3.13 · Material 3 · Android / Web / Windows · `url_launcher` · `share_plus` · tests `flutter_test` · captures golden.
