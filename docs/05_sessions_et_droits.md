# Sessions, rôles et droits — CampusBuddy

**Date :** 3 décembre 2026  
**Périmètre :** connexion locale, trois espaces (administration, enseignant, étudiant), permissions centralisées et partage des données entre les sessions.

---

## 1. Comptes de démonstration

L’authentification est **entièrement locale**. Aucun appel réseau n’est effectué et aucun mot de passe n’est stocké hors de la mémoire de l’application.

| Rôle | Nom | Adresse e-mail | Mot de passe | Groupe |
|---|---|---|---|---|
| Administration | Tasnim Hbaieb | `tasnimhbaieb@campus.fr` | `campus2026` | — |
| Enseignant | Sirine Jmal | `sirinejmal@campus.fr` | `campus2026` | Groupe A |
| Étudiant | Chaima Abessi | `chaimaabessi@etudiant.univ.fr` | `campus2026` | Groupe A |

Ces comptes sont **fictifs** et servent uniquement à la démonstration. L’écran de connexion les affiche explicitement et permet de préremplir le formulaire d’un clic.

Règles de connexion :

- adresse e-mail obligatoire et valide ;
- mot de passe obligatoire, six caractères minimum ;
- un compte désactivé par l’administration est refusé avec un message explicite ;
- un mot de passe incorrect affiche « Mot de passe incorrect. » sans changer de session ;
- la connexion réussie vide l’historique de navigation et ouvre l’espace du rôle.

---

## 2. Architecture des sessions

```text
LoginScreen
    │ AuthService.signIn(email, password)
    ▼
CampusDataController.signIn(account)
    │ currentUser + données partagées
    ▼
MainShell
    ├── Accueil
    ├── Espace rôle (Administration / Mes tâches / Planning)
    ├── Assistant
    └── Profil
```

- `CampusDataController` reste à la racine de l’application : il conserve les événements, les tâches, le profil et les comptes pendant toute la durée du processus.
- `CampusDataScope` expose ce contrôleur aux écrans et widgets.
- `AuthService` ne fait que vérifier les identifiants ; il ne modifie pas la session.
- `PermissionService` est l’unique source de vérité des droits. Les widgets ne comparent jamais directement `UserRole`.
- À la déconnexion, `signOut()` efface uniquement `currentUser` ; les modifications de données restent en mémoire et sont donc visibles au compte suivant.

> Conséquence recherchée : une tâche publiée par l’enseignant est immédiatement visible par l’étudiant après déconnexion/reconnexion, sans base de données ni API.

La session n’est pas persistée sur disque : un redémarrage complet de l’application repart de l’écran de connexion et des données initiales de `MockData`.

---

## 3. Matrice des droits

| Action | Administration | Enseignant | Étudiant |
|---|:---:|:---:|:---:|
| Consulter les événements | ✅ | ✅ | ✅ |
| Favoriser un événement | ❌ | ❌ | ✅ |
| Créer / modifier / supprimer un événement | ✅ | ❌ | ❌ |
| Ajouter / modifier / désactiver un compte | ✅ | ❌ | ❌ |
| Publier une tâche | ❌ | ✅ | ❌ |
| Modifier / supprimer ses propres publications | ❌ | ✅ | ❌ |
| Modifier la publication d’un autre enseignant | ❌ | ❌ | ❌ |
| Créer / modifier / supprimer ses tâches personnelles | ❌ | ❌ | ✅ |
| Voir les publications | ✅ (toutes, suivi) | ✅ (auteur uniquement) | ✅ (son groupe) |
| Cocher une publication | ❌ | ❌ | ✅ (son groupe, état propre à l’étudiant) |
| Modifier le profil étudiant | ❌ | ❌ | ✅ |
| Utiliser l’assistant CampusBuddy AI | ✅ | ✅ | ✅ |

Règles complémentaires :

- l’administration ne peut pas désactiver son propre compte ;
- un compte administrateur ne peut pas être créé ni modifié depuis la feuille de gestion des comptes ;
- l’administration voit les publications pour le suivi, mais ne les modifie pas ;
- un étudiant ne voit jamais les tâches personnelles d’un autre étudiant ;
- l’état coché d’une publication est stocké dans `completedBy`, par identifiant d’étudiant : Chaima peut cocher une tâche sans la cocher pour Nora.

---

## 4. Espaces et navigation

| Rôle | Onglet initial après connexion | Onglet métier | Contenu principal |
|---|---|---|---|
| Administration | 2e onglet (« Administration ») | Administration | Événements (CRUD), comptes (ajout, modification, activation) |
| Enseignant | 2e onglet (« Mes tâches ») | Mes tâches | Publications de l’enseignant, création, modification, suppression |
| Étudiant | 1er onglet (« Accueil ») | Planning | Tâches personnelles, publications du groupe, profil |

La coque `MainShell` contient toujours quatre onglets : **Accueil**, **Espace rôle**, **Assistant**, **Profil**. Le libellé et l’icône du deuxième onglet changent selon le rôle.

- La déconnexion utilise `pushNamedAndRemoveUntil(Routes.login, (_) => false)` : le bouton retour ne peut pas rouvrir la session précédente.
- Les écrans de détail et d’édition utilisent `Navigator.push/pop` avec des modèles typés (`CampusEvent`, `StudyTask`, `UserAccount`).
- L’assistant reçoit le contexte filtré par la session : un étudiant ne voit que ses tâches et les publications de son groupe.

---

## 5. Détail des fonctionnalités par rôle

### Administration

- Créer un événement avec titre, description, catégorie, date, lieu, image, URL et tags.
- Modifier ou supprimer un événement existant après confirmation.
- Ajouter un compte étudiant ou enseignant avec nom, e-mail, mot de passe fictif, rôle, groupe et état actif.
- Modifier un compte, changer son rôle ou son groupe, l’activer ou le désactiver.
- Une désactivation est immédiatement prise en compte par `AuthService` : la personne ne peut plus se connecter.

### Enseignant

- Publier une tâche pour un groupe avec titre, matière, description, date limite, priorité et groupe.
- Modifier ou supprimer uniquement ses propres publications.
- Consulter les événements du campus et l’assistant.
- Le profil est en lecture seule : le formulaire est réservé à l’étudiant.

### Étudiant

- Rechercher et favoriser les événements.
- Ajouter, modifier, terminer et supprimer ses tâches personnelles.
- Consulter les publications destinées à son groupe, les cocher pour lui-même et suivre sa progression.
- Modifier son profil (nom, e-mail, niveau, centres d’intérêt) et le thème clair/sombre.
- Utiliser l’assistant avec ses propres données, sans accès aux tâches privées des autres étudiants.

---

## 6. Vérifications automatisées

Commandes exécutées :

```powershell
dart format lib test
flutter analyze
flutter test
```

Résultat de la dernière exécution complète : **74 tests réussis**, `flutter analyze` sans issue, 8 goldens régénérés puis rejoués sans écart.

Suites concernées :

| Fichier | Couverture |
|---|---|
| `test/auth_service_test.dart` | Connexion des trois comptes, casse/espaces, mauvais mot de passe, e-mail inconnu, validations, compte désactivé, immutabilité de la liste |
| `test/permission_service_test.dart` | Matrice complète des droits, visibilité des tâches, publications par groupe, comptes gérables |
| `test/campus_data_controller_test.dart` | Persistance entre comptes, état coché par étudiant, événements réservés à l’admin, désactivation, publications d’autrui |
| `test/session_flow_test.dart` | Écran de connexion, erreur, redirection des trois rôles, déconnexion sans retour, publication visible après changement de compte |
| `test/widget_test.dart` | Navigation, détail événement, planning, assistant et application d’un plan |
| `test/screenshots_test.dart` | 8 captures golden avec un étudiant connecté |

---

## 7. Limites assumées

- Les comptes et mots de passe sont fictifs et stockés en clair dans `MockData` : c’est un choix de démonstration locale, pas un modèle de sécurité de production.
- La session est en mémoire : elle n’est pas restaurée après fermeture de l’application.
- Les données ne sont pas synchronisées entre appareils.
- Aucun mot de passe n’est haché, aucune API d’authentification distante n’est appelée.
- L’administration ne gère pas les tâches pédagogiques : elle les consulte seulement pour le suivi.
