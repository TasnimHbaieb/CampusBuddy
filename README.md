# CampusBuddy

Application mobile Flutter « compagnon de campus » pour les étudiantes de l’École Supérieure de Commerce de Sfax (Université de Sfax) : trois espaces (administration, enseignant, étudiant), événements, planning, profil, services du campus et assistant IA local.

## 🎯 Objectif

Regrouper dans une seule application les informations et les actions utiles à la vie étudiante : découvrir un événement, le retrouver sur une carte, le partager, suivre ses échéances et accéder aux services du campus.

## ✨ Fonctionnalités

- **Sessions et droits** : connexion e-mail/mot de passe avec validation, trois comptes fictifs, redirection par rôle, déconnexion sans retour arrière et permissions centralisées dans `PermissionService`.
- **Accueil** : recherche instantanée, filtres par catégorie, favoris, grille de raccourcis, liste défilante d’événements.
- **Détail événement** : date, lieu, description, tags, mini-plan, ouverture de site, itinéraire Google Maps, partage natif.
- **Planning** : ajout de tâches personnelles, priorités radio, checkbox, suppression par balayage, double appui pour terminer ; publications de l’enseignant visibles par groupe et cochables individuellement par chaque étudiant.
- **Notifications de tâches** : chaque publication d’un enseignant pour une classe ou un groupe affiche une pastille sur l’onglet Planning et un bandeau listant les nouvelles tâches ; la lecture est enregistrée dans SQLite pour chaque étudiant.
- **Administration** : création/modification/suppression d’événements avec import d’une illustration (PNG/JPG/WebP, 5 Mo maximum), aperçu et image par défaut adaptée à la catégorie ; ajout et gestion des comptes étudiants/enseignants, activation et désactivation.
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

Les ressources graphiques sont générées localement par `tools/generate_assets.py` et `tools/generate_logo.py` (logo de la palette sarcelle/terracotta et icônes Android, web et Windows), puis déclarées dans `pubspec.yaml`.

## 🚀 Lancement

```powershell
flutter pub get
flutter run              # Windows, Chrome, Edge ou appareil Android connecté
flutter analyze
flutter test
flutter build apk --release
flutter build windows --release
```

La suite compte **126 tests** (unitaires, widgets, parcours de session, notifications et 8 captures golden). Pour régénérer les captures d’écran :

```powershell
flutter test --update-goldens test/screenshots_test.dart
```

### 🔐 Sessions de démonstration

L’application démarre sur l’écran de connexion. Trois comptes fictifs sont proposés, avec le mot de passe commun `campus2026` :

| Rôle | Adresse e-mail | Accès principal |
|---|---|---|
| Administration | `tasnim.hbaieb@escs.rnu.tn` | Événements et comptes |
| Enseignant | `sirine.jmal@escs.rnu.tn` | Publications pour le Groupe A |
| Étudiant | `chaima.abessi@etudiant.escs.rnu.tn` | Événements, planning, profil |

Les raccourcis et les fiches d’événements ouvrent des pages réelles de l’ESC Sfax (site officiel, bibliothèque, scolarité, stages, clubs, manifestations sportives et culturelles).

Les droits sont centralisés dans `lib/services/permission_service.dart`. Les données restent dans `CampusDataController` : une publication créée par l’enseignant est visible par l’étudiant après déconnexion/reconnexion, sans API ni base de données. La session elle-même n’est pas persistée après fermeture de l’application.

Les règles de droits sont centralisées dans `PermissionService` et couvertes par `test/permission_service_test.dart` et `test/session_flow_test.dart`.

### 🤖 CampusBuddy AI

Par défaut, l’assistant utilise un **moteur local déterministe** : aucune clé, aucun appel réseau, réponses calculées à partir des données de l’application. Pour brancher un backend LLM (la clé du modèle reste côté serveur) :

```powershell
flutter run --dart-define=CAMPUS_AI_ENDPOINT=https://exemple.fr/api/chat
```

Le contrat JSON attendu, les données transmises et les points de configuration sont définis dans `lib/services/ai_service.dart`, `lib/services/backend_ai_service.dart` et `lib/services/ai_http_client.dart`.

## 📚 Ressources

| Ressource | Fichier |
|---|---|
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
