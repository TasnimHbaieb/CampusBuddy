# Rapport d’intégration de l’IA — CampusBuddy

**Outil utilisé :** assistant de code IA intégré à l’environnement OpenCode (modèle Big Pickle), complété par la documentation officielle Flutter.  
**Période :** préparation et développement, novembre 2026.  
**Objectif du rapport :** documenter de manière transparente quatre cas concrets d’utilisation, les prompts soumis, le contenu généré brut et la validation critique effectuée par l’équipe.

---

## 1. Transparence et principes d’utilisation

L’IA a été employée comme **assistante de production et de relecture**, jamais comme décideuse fonctionnelle. Les décisions suivantes ont été prises par l’équipe humaine :

- le choix du domaine (compagnon étudiant) et des personas ;
- le périmètre fonctionnel (trois onglets + détail événement) ;
- l’architecture des dossiers `models/`, `data/`, `screens/`, `widgets/`, `services/` ;
- le jeu de données local et les choix d’UI/UX ;
- l’acceptation finale de chaque extrait de code après vérification.

Règles d’ingénierie des prompts appliquées :

| Règle | Application concrète |
|---|---|
| Contexte explicite | « Application Flutter 3.47 / Dart 3.13, Material 3, projet CampusBuddy » |
| Contraintes techniques | « Pas de provider externe, utiliser setState et ValueNotifier, routes nommées » |
| Format attendu | « Donne uniquement le fichier Dart, avec commentaires français » |
| Demande de validation | « Signale les API dépréciées et les Risques de layout » |
| Itération | Reformulation après chaque erreur détectée par `flutter analyze` |

**Validation systématique :** `dart format`, `flutter analyze` (0 issue), `flutter test` (3 tests), puis génération des captures golden (4 écrans + vue large). Aucun extrait généré n’a été intégré directement sans cette étape.

---

## 2. Cas 1 — Architecture modulaire et modèle `CampusEvent`

### Prompt soumis

> Dans un projet Flutter 3.47 / Dart 3.13 nommé campus_buddy, crée une architecture modulaire avec lib/models, lib/screens, lib/widgets. Génère le modèle CampusEvent (id, title, description, category enum, DateTime start, location, imageAsset, url optionnel, tags, isFavorite) avec copyWith et toMap/fromMap. Prévois aussi StudyTask et StudentProfile. Utilise des commentaires en français et aucune dépendance externe.

### Contenu généré par l’IA (extrait brut)

```dart
class CampusEvent {
  const CampusEvent({
    required this.id,
    required this.title,
    required this.start,
    required this.location,
    this.isFavorite = false,
  });
  final String id;
  final String title;
  final DateTime start;
  final String location;
  final bool isFavorite;

  CampusEvent copyWith({bool? isFavorite}) => CampusEvent(
        id: id,
        title: title,
        start: start,
        location: location,
        isFavorite: isFavorite ?? this.isFavorite,
      );
}

// Données de démonstration
static const List<CampusEvent> events = [
  CampusEvent(
    id: 'evt-1',
    title: 'Atelier Flutter',
    start: DateTime(2026, 11, 28, 9, 30), // ⚠ non constant
    location: 'Salle B204',
  ),
];
```

### Améliorations et validation effectuées par l’équipe

1. **Erreur de const :** `DateTime(...)` n’est pas constructible en constant. `MockData.events` et `MockData.tasks` sont passés en `static final`.
2. **Champs manquants :** ajout de `description`, `category`, `imageAsset`, `url`, `tags` et de `EventCategory` / `TaskPriority` avec extensions `label`, `icon`, `color`, `asset`.
3. **Sérialisation complète :** `toMap()` / `fromMap()` avec `EventCategory.values.byName` et `DateTime.parse`, afin de préparer une persistance future.
4. **Égalité métier :** `operator ==` et `hashCode` basés sur `id` et `isFavorite` pour fiabiliser les comparaisons de listes.
5. **Structuration :** extraction de `EventCategory` dans son propre fichier et ajout de `QuickAction` dans `student_profile.dart`.
6. **Validation :** `flutter analyze` a signalé les erreurs de constantes ; correction puis analyse sans issue.

---

## 3. Cas 2 — Gestes avancés sur la carte d’événement

### Prompt soumis

> Écris un widget Flutter EventCard avec Image.asset, Row/Column, et quatre gestes : appui simple pour ouvrir le détail, double appui pour ajouter aux favoris, appui long pour le même effet, balayage horizontal pour basculer le favori. Ajoute un retour visuel immédiat (cœur animé). Material 3, commentaires français.

### Contenu généré par l’IA (extrait brut)

```dart
InkWell(
  onTap: () => onOpen(),
  onDoubleTap: () => onToggleFavorite(),
  onLongPress: () => onToggleFavorite(),
  child: Card(
    child: Stack(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Image.asset(event.imageAsset, fit: BoxFit.cover),
            Text(event.title),
          ],
        ),
        Icon(Icons.favorite, color: Colors.red),
      ],
    ),
  ),
)
```

### Améliorations et validation effectuées par l’équipe

1. **Conflit appui simple / double appui :** avec l’extrait brut, `onTap` déclenche la navigation avant que le double appui ne soit détecté. Un `Timer` de 220 ms retarde l’ouverture ; `onDoubleTap` et `onLongPress` l’annulent. Les timers sont annulés dans `dispose`.
2. **Erreur de layout :** `CrossAxisAlignment.stretch` dans une `Stack` sans hauteur contrainte produit `BoxConstraints forces an infinite height`. La carte est enveloppée dans `SizedBox(height: 132)`.
3. **Import manquant :** `HapticFeedback` appartient à `package:flutter/services.dart`, pas à `material.dart`. Import ajouté dans `event_card.dart`, `task_tile.dart` et `event_detail_screen.dart`.
4. **Retour visuel réel :** `AnimatedOpacity` + `IgnorePointer` superposent un grand cœur rouge pendant 650 ms ; `HapticFeedback.lightImpact()` donne un retour tactile.
5. **Hiérarchie des gestes :** `GestureDetector(onHorizontalDragEnd)` enveloppe l’`InkWell`, ce qui permet le balayage sans casser le défilement vertical de la liste.
6. **Validation :** test widget « Le détail reçoit un modèle… » passe ; les captures golden montrent l’état favori correct.

---

## 4. Cas 3 — Services plateforme (`url_launcher`, `share_plus`)

### Prompt soumis

> Dans un service Dart Flutter, ouvre une URL avec url_launcher, ouvre Google Maps pour une adresse, et partage un texte avec share_plus. Gère les erreurs et renvoie un booléen. Ajoute une méthode pour afficher un SnackBar de résultat.

### Contenu généré par l’IA (extrait brut)

```dart
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class PlatformServices {
  static Future<bool> openUrl(String url) async {
    final uri = Uri.parse(url);
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<void> share(String text, {String? subject}) async {
    await Share.share(text, subject: subject); // ⚠ API dépréciée
  }

  static Future<bool> openMap(String query) async {
    final url = 'https://www.google.com/maps/search/?api=1&query=$query';
    return openUrl(url); // ⚠ query non encodée
  }
}
```

### Améliorations et validation effectuées par l’équipe

1. **API dépréciée :** `flutter analyze` a signalé `Share.share`. Migration vers `SharePlus.instance.share(ShareParams(text: text, subject: subject))` (share_plus 13.3).
2. **Résilience :** `try/catch` autour de `launchUrl` et de `share`, retour `false` en cas d’échec ; `Uri.tryParse` et vérification `hasScheme`.
3. **Sécurité des URL :** la requête Maps est construite avec `Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': query})`, ce qui encode correctement les espaces et caractères spéciaux.
4. **Homogénéisation :** `share` retourne désormais `Future<bool>` comme `openUrl`/`openMap`, et `showResultSnackBar(context, success, failure, ok)` centralise le feedback.
5. **Intégration :** utilisé depuis l’accueil (raccourcis), le détail (site, itinéraire, partage) et le profil (site, partage).
6. **Validation :** analyse sans avertissement ; les plugins sont correctement enregistrés dans `pubspec.yaml` et les chemins de fallback sont testés par lecture de code.

---

## 5. Cas 4 — Profil responsive et thème réactif global

### Prompt soumis

> Crée un écran Profil Flutter avec TextField, RadioGroup de niveau, CheckboxListTile d’intérêts, un avatar Image.asset et un interrupteur de thème sombre. Le thème doit être modifiable depuis le profil et appliqué à tout MaterialApp. Prévois une mise en page responsive avec LayoutBuilder.

### Contenu généré par l’IA (extrait brut)

```dart
@override
void initState() {
  super.initState();
  _darkMode = Theme.of(context).brightness == Brightness.dark; // ⚠ trop tôt
}

Widget build(BuildContext context) {
  return LayoutBuilder(builder: (context, constraints) {
    final wide = constraints.maxWidth > 700;
    return Row(children: [
      SizedBox(width: double.infinity, child: identityCard), // ⚠ largeur infinie
      Expanded(child: form),
    ]);
  });
}
```

### Améliorations et validation effectuées par l’équipe

1. **Inheritance trop précoce :** `Theme.of(context)` dans `initState` déclenche une assertion. Déplacement dans `didChangeDependencies` avec garde `_themeInitialized`.
2. **Largeur infinie :** dans une `Row`, un enfant non flexible reçoit `maxWidth = infinity`. La carte d’identité a désormais une largeur fixe de 320 px en mode large et occupe toute la largeur en mode étroit.
3. **Débordement de texte :** le titre « Informations personnelles » débordait de 40 px ; il est enveloppé dans `Expanded`.
4. **Thème global :** introduction de `ThemeModeScope` (`InheritedWidget` portant un `ValueNotifier<ThemeMode>`) et de `ValueListenableBuilder` autour de `MaterialApp`. Le profil écrit dans le notifier, la racine reconstruit le thème.
5. **Cohérence d’état :** `_setDarkMode` met à jour l’interrupteur local et le notifier global en une seule méthode, évitant une dérive entre UI et thème effectif.
6. **Validation :** les trois tests widget passent (navigation, détail, ajout de tâche) et la capture du profil est générée sans erreur de layout.

---

## 6. Bilan critique

| Critère | Apport de l’IA | Correction humaine nécessaire |
|---|---|---|
| Rapidité | Structure de dossiers et modèles générée en quelques minutes | Découpage affiné (`utils/`, `theme/`, `services/`) |
| Qualité Dart | Syntaxe correcte dans l’ensemble | API dépréciées, constantes, imports |
| UI/UX | Compositions Row/Column/Stack proposées | Contraintes de layout, conflits de gestes, responsive |
| Navigation | Routes et `push`/`pop` suggérées | Passage typé du modèle et retour de copie mise à jour |
| Transparence | Prompts conservés dans ce rapport | Chaque extrait relu, testé et commenté |

L’IA a accéléré la production de code standard mais a introduit des erreurs typiques (constantes non constantes, API dépréciées, contraintes de layout, gestes concurrents). La valeur pédagogique du projet réside précisément dans leur identification et leur correction, validées par les outils Flutter et les tests automatisés.

---

## 7. Commandes de validation utilisées

```powershell
dart format lib test
flutter analyze
flutter test test/widget_test.dart
flutter test --update-goldens test/screenshots_test.dart
flutter build apk --release
flutter build windows --release
```
