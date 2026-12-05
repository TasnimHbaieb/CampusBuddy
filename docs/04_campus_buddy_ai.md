# Dossier technique — CampusBuddy AI

**Date :** 3 décembre 2026  
**Projet :** CampusBuddy (Flutter 3.47.7 stable / Dart 3.13.5, Material 3)  
**Périmètre :** ajout d’un assistant conversationnel connecté aux données locales de l’application, sans recréer l’application existante.

---

## 1. Analyse de l’existant et architecture retenue

### 1.1 État du projet avant modification

- **Écrans :** `HomeScreen` (recherche, filtres, favoris, raccourcis), `EventDetailScreen`, `PlannerScreen`, `ProfileScreen`, coque `MainShell` à trois onglets.
- **Modèles :** `CampusEvent` (id, titre, description, catégorie, date, lieu, image, URL, tags, favori), `EventCategory`, `StudyTask` (titre, matière, échéance, priorité, état), `StudentProfile` (nom, e-mail, niveau, centres d’intérêt, avatar), `QuickAction`.
- **Données :** `lib/data/mock_data.dart` : trois comptes fictifs, six événements (3 au 12 décembre 2026), cinq tâches dont une publication enseignante pour le Groupe A, quatre raccourcis, profil « Chaima Abessi ».
- **Services :** `PlatformServices` (`url_launcher`, `share_plus`), formatage de dates, thèmes Material 3 via `ValueNotifier<ThemeMode>`.
- **Navigation :** routes nommées `/` et `/event-detail`, passage typé de `CampusEvent` et retour d’une copie mise à jour.
- **État :** chaque écran possédait sa propre copie des données. C’est le point bloquant pour un assistant « connecté » : il ne pouvait pas voir les favoris, tâches ou centres d’intérêt modifiés par l’utilisateur.

### 1.2 Comparaison des trois approches envisagées

| Approche | Avantages | Inconvénients | Décision |
|---|---|---|---|
| Appel direct à une API LLM depuis Flutter | Réponses libres riches ; peu de code client | Clé API exposée dans le binaire, coût, latence, dépendance réseau, réponses non vérifiables | **Rejeté** : aucune clé secrète ne doit être embarquée |
| Backend intermédiaire dédié | Clé protégée côté serveur, contrôle du prompt, validation des réponses, quota maîtrisé | Serveur à héberger et à configurer, hors périmètre d’un projet de trois semaines sans identifiants | **Architecture prévue et implémentée**, mais non activée par défaut |
| Moteur local déterministe | Zéro clé, zéro coût, réponses reproductibles et entièrement fondées sur les données, explicable en soutenance | Pas de génération de texte libre, compréhension limitée à des intentions définies | **Choisi par défaut** |

La solution livrée est donc **hybride** : un moteur local fonctionnel immédiatement, derrière une interface `AiService`, plus un adaptateur `BackendAiService` activable uniquement par `--dart-define=CAMPUS_AI_ENDPOINT=...`. Le changement de moteur ne touche ni l’écran ni les modèles de conversation.

### 1.3 Couches

```text
Ui (AiAssistantScreen, AiChatBubble, AiSuggestionChip)
        │  question + historique
        ▼
Contrat AiService  ──► LocalAiService   (déterministe, données locales)
        │                  ▲
        └──────────────► BackendAiService (HTTPS, JSON validé, IDs revérifiés)
                           ▲
                           │ AiContext (instantané sans e-mail)
        CampusDataController / CampusDataScope
        (événements, tâches, profil partagés avec Accueil / Planning / Profil)
```

- **Interface** : `AiService.respond(prompt, context, history)` + `AiServiceException`, `AiServiceFactory` (sélection du moteur au démarrage).
- **Contexte** : `AiContext` et `AiContextService.fromController(...)` préparent les données au moment de l’envoi.
- **Modèles** : `AiMessage`, `AiPlan`, `AiPlanItem`, `AiResponse`, `AiSource`.
- **Interface graphique** : aucun calcul métier dans l’écran ; il collecte, délègue, affiche et gère les erreurs.
- **État partagé** : `CampusDataController` (ValueNotifier) + `CampusDataScope` (InheritedNotifier) injectés depuis `main.dart`.

### 1.4 Intégration non destructive

L’accueil, le planning et le profil ont été refactorés pour lire/écrire le contrôleur partagé au lieu de copies locales. Leurs comportements (favoris, filtres, formulaires, gestes, thème sombre, navigation détaillée) restent identiques. Un quatrième onglet « Assistant », une entrée sur l’accueil, un bouton dans le planning et la route `/ai-assistant` ont été ajoutés. Les sessions administration, enseignant et étudiant ont ensuite été ajoutées au même contrôleur : l’assistant reçoit désormais un contexte filtré par `PermissionService`, donc uniquement les tâches visibles par le compte connecté. Les captures et tests existants ont été conservés puis régénérés.

---

## 2. Fichiers créés et modifiés

### Créés

| Fichier | Rôle |
|---|---|
| `lib/models/ai_message.dart` | Messages, réponse normalisée, plan, source |
| `lib/services/ai_service.dart` | Contrat, exception, factory local/backend |
| `lib/services/ai_context_service.dart` | Instantané des données + payload backend sans e-mail |
| `lib/services/local_ai_service.dart` | Moteur déterministe : intentions, recherche, priorisation |
| `lib/services/backend_ai_service.dart` | Adaptateur JSON : validation, timeouts, IDs revérifiés |
| `lib/services/ai_http_client.dart`, `ai_http_client_io.dart`, `ai_http_client_stub.dart` | Client HTTP conditionnel (`dart:io`) et stub Web |
| `lib/services/ai_http_exception.dart` | Erreurs réseau/HTTP lisibles |
| `lib/screens/ai_assistant_screen.dart` | Écran de conversation, état d’envoi, retry, application d’un plan |
| `lib/widgets/ai_chat_bubble.dart` | Bulles, résultats d’événements, carte de planning, erreurs |
| `lib/widgets/ai_suggestion_chip.dart` | Suggestions cliquables |
| `lib/state/campus_data_controller.dart`, `campus_data_scope.dart` | État partagé |
| `test/ai_service_test.dart` | 14 tests unitaires du moteur local |
| `test/backend_ai_service_test.dart` | 8 tests du parseur/backend simulé |
| `test/ai_assistant_screen_test.dart` | 12 tests widget de l’assistant |
| `docs/04_campus_buddy_ai.md` | Ce dossier |

### Modifiés

`lib/main.dart` (injection de l’état et des dépendances IA), `lib/routes.dart` (route `/ai-assistant`), `lib/screens/main_shell.dart` (4 onglets), `lib/screens/home_screen.dart` (état partagé + entrée IA), `lib/screens/planner_screen.dart` (état partagé + bouton IA), `lib/screens/profile_screen.dart` (synchronisation du profil), `lib/models/study_task.dart` (`isAiPlanned`), `lib/widgets/task_tile.dart` (badge IA), `test/widget_test.dart` (6 tests d’intégration), `test/screenshots_test.dart` (8 captures), `README.md`, `docs/03_rapport_captures_ecran.md`, `screenshots/*.png`.

---

## 3. Fonctionnement technique du moteur

### 3.1 Moteur local (activé par défaut)

1. **Normalisation** : minuscules, suppression des accents, ponctuation remplacée par des espaces (`normalizeFrench`). « Événements technology… » devient une suite de jetons comparables aux tags et descriptions.
2. **Classification d’intention** : salutation, planning, services, centres d’intérêt, recherche d’événement, capacités, question hors périmètre.
3. **Filtrage des données réelles** : catégorie (sport / culture / études / social), fenêtre temporelle (aujourd’hui, demain, cette semaine, week-end, ce mois), favoris, mots-clés sur titre + description + lieu + tags.
4. **Réponse fondée** : composition à partir des objets `CampusEvent` retrouvés. Aucun texte libre n’est généré : si rien ne correspond, l’assistant l’indique explicitement et propose d’élargir la recherche.
5. **Priorisation des tâches** : score = priorité (faible 10, moyenne 22, urgente 38) + proximité de l’échéance (dépassée +60, ≤24 h +30, ≤72 h +20, ≤7 jours +10), départage par date. Le message explique chaque choix (« priorité urgente, échéance demain »).
6. **Planning proposé** : créneaux de 1 h 30 à partir de 18 h, un par jour, jamais dans le passé, ramenés avant l’échéance si nécessaire. `AiPlan` est renvoyé avec la réponse ; **rien n’est modifié automatiquement**.

Un délai simulé de 420 ms rend l’indicateur de génération visible ; il est nul dans les tests unitaires.

### 3.2 Backend optionnel

`AiServiceFactory.create()` lit `CAMPUS_AI_ENDPOINT`. Si la variable est absente ou invalide, le moteur local est utilisé. Sinon, `BackendAiService` :

- envoie `message`, `context`, `history` (8 derniers messages) et des instructions qui interdisent l’invention ;
- impose un timeout de 20 s sur connexion, envoi et lecture ;
- attend un objet JSON `{ message, eventIds, suggestions, planSummary, plan }` ;
- **revérifie chaque identifiant** dans le contexte : événement inconnu ou tâche terminée/inconnue est ignoré ;
- convertit erreurs HTTP, timeouts, JSON illisible et réponses vides en `AiServiceException` avec message utilisateur.

Aucune clé n’est présente dans le code Flutter : l’authentification auprès du modèle reste côté serveur.

---

## 4. Transmission des données CampusBuddy

- Au moment où l’utilisateur envoie une question, `AiContextService.fromController` capture le profil, les événements, les tâches visibles par la session et les raccourcis depuis `CampusDataController`. Les favoris et les tâches modifiés dans les autres onglets sont donc visibles immédiatement ; un étudiant ne voit que ses tâches personnelles et les publications de son groupe.
- Une modification /**annulée** ou non appliquée ne touche pas le contrôleur : le plan reste une proposition.
- Le contexte local est passé directement au moteur ; pour le backend, `toBackendJson()` envoie uniquement `now`, `level`, `interests`, événements (id/titre/catégorie/date/lieu/description/tags), tâches (id/titre/matière/échéance/priorité/état) et raccourcis (libellé/URL). **L’adresse e-mail et le nom complet ne sont jamais transmis.**
- Le résultat est normalisé en `AiResponse` (texte, événements validés, plan, suggestions, source) avant d’atteindre l’écran. L’écran ne manipule jamais de JSON brut.

---

## 5. Fonctionnalités réellement opérationnelles

- Conversation avec messages utilisateur/assistant, horodatage, indicateur « Analyse des données CampusBuddy… », suggestions, nouvelle conversation.
- Salutation personnalisée, recherche « Quels événements culturels sont disponibles ? », « Événements technologiques cette semaine », recherche par mot-clé (IA, Flutter, yoga…), favoris, centres d’intérêt du profil.
- Résultats cliquables qui ouvrent `EventDetailScreen` via `Routes.eventDetail`, avec synchronisation du favori au retour.
- Réponses d’absence de résultat, questions hors périmètre, erreurs et réponses vides avec bouton « Réessayer » (sans duplication de la question).
- Planning : classement expliqué, « Quelle tâche en premier ? », proposition de créneaux, bouton d’application explicite, création de tâches `isAiPlanned` visibles dans l’onglet Planning avec badge « Créneau proposé par l’IA ». Les tâches d’origine ne sont pas modifiées.
- Services : liste des raccourcis réellement présents dans `MockData`.
- Responsive (conversation centrée à 900 px, grille mobile) et thèmes clair/sombre.

---

## 6. Tests exécutés et résultats

Commandes réellement exécutées :

```powershell
dart format lib test
flutter analyze
flutter test
flutter test --update-goldens test/screenshots_test.dart
```

Résultats de la dernière exécution complète :

- `flutter analyze` : **No issues found**.
- `flutter test` : **74 tests réussis**, 0 échec :
  - 14 tests unitaires du moteur local (catégories, période, mots-clés, favoris, intérêts, planning, données vides, limites) ;
  - 8 tests du backend simulé (payload sans e-mail, historique limité, IDs inconnus ignorés, plan invalide, JSON illisible/vide, erreurs réseau) ;
  - 12 tests widget de l’assistant (accueil, envoi, suggestion, indicateur, erreur + retry, réponse vide, application d’un plan, navigation détail, champ vide, thème sombre, backend, écran large) ;
  - 6 tests d’intégration application (4 onglets, entrée accueil, tâche partagée avec l’IA, plan appliqué visible dans le planning, détail et formulaire existants) ;
  - 6 tests d’authentification (trois comptes, validations, mauvais mot de passe, compte désactivé) ;
  - 10 tests de permissions (matrice des droits, visibilité et édition des tâches) ;
  - 5 tests du contrôleur partagé (persistance entre comptes, état coché par étudiant, événements et comptes) ;
  - 5 tests de parcours de session (connexion, redirection, déconnexion, publication visible après changement de compte) ;
  - 8 goldens régénérés puis rejoués sans écart.

Les captures utilisent une horloge injectée afin d’éviter un golden instable dû à l’heure affichée dans les bulles.

---

## 7. Configurations ou identifiants restant à fournir

Aucun identifiant n’est nécessaire pour la démonstration : le moteur local fonctionne immédiatement.

Pour activer réellement un modèle tiers :

1. Déployer un backend HTTPS qui détient la clé du modèle (variable d’environnement serveur, jamais dans le dépôt Flutter).
2. Exposer un endpoint `POST` acceptant la charge décrite dans `lib/services/backend_ai_service.dart` et répondant le JSON normalisé.
3. Lancer l’application avec `--dart-define=CAMPUS_AI_ENDPOINT=https://…/api/chat`.
4. Prévoir authentication côté serveur, limitation de débit, journalisation sans données personnelles et gestion des erreurs fournisseur.
5. Sur le Web, le backend optionnel est volontairement désactivé (stub) : le moteur local reste utilisé.

---

## 8. Limites de la solution

- Les données sont locales et en mémoire : elles reviennent à l’état initial au redémarrage ; pas de base de données ni de synchronisation serveur.
- Le moteur local est **déterministe et à intentions** : il ne comprend pas librement toute formulation, ne sait pas raisonner sur des informations absentes de `MockData` et ne doit pas être présenté comme un LLM génératif.
- La priorisation est une heuristique simple (priorité + échéance) ; elle ne tient pas compte des créneaux d’événements, des conflits de calendrier ni de la durée réelle des tâches.
- Le backend n’est pas déployé dans ce projet : sans configuration, l’interface affiche honnêtement « Analyse locale · aucune donnée envoyée ».
- Langue principale : français ; la normalisation couvre les accents français courants.
- Le planning proposé ajoute des créneaux ; il ne remplace pas les tâches et ne supprime rien.

---

## 9. Points à maîtriser pour la soutenance

1. **Pourquoi un moteur local ?** Contrainte de sécurité (pas de clé dans l’app), coût nul, démonstrable hors ligne, réponses vérifiables — critères décisifs pour un projet de trois semaines.
2. **Ne pas survendre :** dire « assistant déterministe connecté aux données de l’application », pas « ChatGPT intégré », tant qu’aucun backend n’est branché.
3. **Séparation des responsabilités :** l’écran affiche, le contrat `AiService` abstrait, le contexte prépare les données, le moteur décide, le widget met en forme.
4. **Anti-invention :** les événements affichés sont des instances de `CampusEvent` présentes dans le contexte ; les IDs renvoyés par un backend sont revérifiés ; une absence de résultat est explicitée.
5. **État partagé :** `CampusDataController` est la source unique de vérité : c’est ce qui rend l’IA « connectée » aux favoris, tâches et profil réels.
6. **Consentement explicite :** le plan est une proposition ; l’étudiant clique sur « Ajouter ces créneaux ». Les créneaux créés portent `isAiPlanned` et restent modifiables/supprimables.
7. **Réutilisation de la navigation :** la fiche événement est ouverte par la route existante, avec retour du modèle mis à jour — aucune duplication d’écran.
8. **Qualité logicielle :** `flutter analyze` sans issue, 74 tests exécutés, goldens régénérés, horloge injectée pour la stabilité, erreurs réseau et réponses invalides couvertes.
9. **Évolution naturelle :** brancher le backend ne change que `CAMPUS_AI_ENDPOINT` ; l’UI, les modèles et les tests de validation restent en place. C’est la démonstration d’une architecture ouverte et défendable.
