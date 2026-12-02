# CampusBuddy

Application mobile Flutter « compagnon de campus » : événements étudiants, planning personnel, profil et services du campus.

## 🎯 Objectif

Regrouper dans une seule application les informations et les actions utiles à la vie étudiante : découvrir un événement, le retrouver sur une carte, le partager, suivre ses échéances et accéder aux services du campus.

## ✨ Fonctionnalités

- **Accueil** : recherche instantanée, filtres par catégorie, favoris, grille de raccourcis, liste défilante d’événements.
- **Détail événement** : date, lieu, description, tags, mini-plan, ouverture de site, itinéraire Google Maps, partage natif.
- **Planning** : ajout de tâches, priorités radio, checkbox, suppression par balayage, double appui pour terminer.
- **Profil** : formulaire, niveaux radio, centres d’intérêt, mode sombre global, liens et partage.
- **Gestes** : appui simple, double appui, appui long, balayage horizontal avec retour haptique et animations.
- **Thème** : Material 3 clair / sombre piloté par un `ValueNotifier` partagé.
- **Responsive** : contenu centré (largeur maximale de 1 000 px), événements en deux colonnes sur écran large, `LayoutBuilder`, `GridView`, `Wrap`, `SafeArea`.

## 📁 Structure du code

```text
lib/
├── main.dart                 # racine, thème réactif
├── routes.dart               # routes nommées (/ et /event-detail)
├── data/mock_data.dart       # données locales déterministes
├── models/                   # CampusEvent, EventCategory, StudyTask, StudentProfile
├── screens/                  # Home, Planner, Profile, EventDetail, MainShell
├── services/                 # url_launcher + share_plus
├── theme/                    # thèmes Material 3
├── utils/                    # formatage des dates en français
└── widgets/                  # EventCard, TaskTile, QuickActionCard, etc.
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

Pour régénérer les captures d’écran :

```powershell
flutter test --update-goldens test/screenshots_test.dart
```

## 📚 Livrables

| Livrable | Fichier |
|---|---|
| Cahier des charges et architecture | [`docs/01_cahier_des_charges.md`](docs/01_cahier_des_charges.md) |
| Rapport d’intégration de l’IA | [`docs/02_rapport_integration_ia.md`](docs/02_rapport_integration_ia.md) |
| Rapport de captures d’écran | [`docs/03_rapport_captures_ecran.md`](docs/03_rapport_captures_ecran.md) |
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
