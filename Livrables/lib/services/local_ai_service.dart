import 'package:campus_buddy/models/ai_message.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/event_category.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/services/ai_context_service.dart';
import 'package:campus_buddy/services/ai_service.dart';
import 'package:campus_buddy/utils/format.dart';

/// Moteur de réponse local, déterministe et explicable.
///
/// Il ne génère pas de texte libre : il classe l'intention de la question,
/// filtre les données réelles de CampusBuddy, puis compose une réponse à
/// partir de ces données. Aucun événement, lieu ou horaire n'est inventé.
class LocalAiService implements AiService {
  LocalAiService({this.latency = const Duration(milliseconds: 420)});

  /// Délai simulé pour rendre l'indicateur de génération visible.
  final Duration latency;

  @override
  bool get isRemote => false;

  static const List<String> _suggestions = <String>[
    'Événements culturels',
    'Événements cette semaine',
    'Événements pour mes intérêts',
    'Quelle tâche en premier ?',
    'Organise mes tâches',
  ];

  static const Map<String, String> _accents = <String, String>{
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ä': 'a',
    'ã': 'a',
    'å': 'a',
    'ç': 'c',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ñ': 'n',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'ö': 'o',
    'õ': 'o',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ý': 'y',
    'ÿ': 'y',
    'œ': 'oe',
    'æ': 'ae',
  };

  static const Set<String> _stopWords = <String>{
    'alors',
    'au',
    'aux',
    'avec',
    'ce',
    'cet',
    'cette',
    'ces',
    'dans',
    'de',
    'des',
    'du',
    'elle',
    'en',
    'est',
    'et',
    'eux',
    'il',
    'je',
    'la',
    'le',
    'les',
    'leur',
    'lui',
    'ma',
    'mais',
    'me',
    'mes',
    'moi',
    'mon',
    'ne',
    'nos',
    'notre',
    'nous',
    'on',
    'ou',
    'par',
    'pas',
    'pour',
    'qu',
    'que',
    'quel',
    'quelle',
    'quels',
    'quelles',
    'qui',
    'sa',
    'se',
    'ses',
    'son',
    'sont',
    'sur',
    'ta',
    'te',
    'tes',
    'toi',
    'ton',
    'tu',
    'un',
    'une',
    'vos',
    'votre',
    'vous',
    'y',
    'a',
    'ai',
    'as',
    'aujourd',
    'hui',
    'demain',
    'semaine',
    'mois',
    'jour',
    'jours',
    'trouve',
    'cherche',
    'donne',
    'voir',
    'affiche',
    'liste',
    'quoi',
    'comment',
    'combien',
    'quand',
    'disponible',
    'disponibles',
    'interessant',
    'interessants',
    'interessante',
    'aider',
    'aide',
    'peux',
    'veux',
    'aimerais',
    'savoir',
    'plus',
    'aussi',
    'tous',
    'toutes',
    'tout',
    'evenement',
    'evenements',
    'activite',
    'activites',
    'programme',
    'agenda',
    'propose',
    'propositions',
    'correspondent',
    'correspond',
    'recommande',
    'recommandes',
    'conseille',
    'organise',
    'organiser',
    'planning',
    'tache',
    'taches',
    'premier',
    'premiere',
    'commencer',
    'terminer',
    'faire',
    'ordre',
    'urgence',
    'urgent',
    'urgente',
    'priorite',
    'priorites',
    'echeance',
    'echeances',
    'deadline',
    'reviser',
    'revision',
    'revisions',
    'favori',
    'favoris',
    'technologique',
    'technologiques',
  };

  static const Set<String> _timeWords = <String>{
    'cette',
    'semaine',
    'aujourd',
    'hui',
    'demain',
    'week',
    'end',
    'mois',
    'jour',
    'jours',
    'soir',
    'matin',
  };

  static const Set<String> _sportWords = <String>{
    'sport',
    'sportif',
    'sportive',
    'sportifs',
    'football',
    'yoga',
    'gymnase',
    'competition',
    'terrain',
    'match',
    'tournoi',
  };

  static const Set<String> _cultureWords = <String>{
    'culture',
    'culturel',
    'culturelle',
    'culturels',
    'festival',
    'musique',
    'exposition',
    'expo',
    'theatre',
    'spectacle',
    'gastronomie',
    'concert',
  };

  static const Set<String> _studyWords = <String>{
    'etude',
    'etudes',
    'etudiant',
    'etudiante',
    'atelier',
    'conference',
    'cours',
    'technologie',
    'technologies',
    'technologique',
    'technologiques',
    'informatique',
    'numerique',
    'ia',
    'flutter',
    'dart',
    'apprendre',
    'formation',
    'intelligence',
    'artificielle',
  };

  static const Set<String> _socialWords = <String>{
    'social',
    'sociale',
    'sociaux',
    'rencontre',
    'association',
    'associations',
    'convivial',
    'conviviale',
    'petit',
    'dejeuner',
    'amis',
  };

  @override
  Future<AiResponse> respond({
    required String prompt,
    required AiContext context,
    required List<AiMessage> history,
  }) async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }

    final String normalized = normalizeFrench(prompt);
    if (normalized.isEmpty) {
      return const AiResponse(
        text:
            'Posez-moi une question sur les événements, votre planning ou les '
            'services du campus.',
        suggestions: _suggestions,
      );
    }

    if (_isGreeting(normalized)) return _greeting(context);
    if (_isPlanning(normalized)) return _planning(context, normalized);
    if (_isServices(normalized)) return _services(context);
    if (_isInterestQuery(normalized)) {
      return _interestEvents(context, normalized);
    }
    if (_isEventQuery(normalized)) return _eventSearch(context, normalized);
    if (_isCapabilities(normalized)) return _capabilities(context);
    return _fallback(context);
  }

  // ---------------------------------------------------------------------------
  // Intentions
  // ---------------------------------------------------------------------------

  bool _isGreeting(String value) {
    if (value.split(' ').length > 6) return false;
    return RegExp(r'^(bonjour|bonsoir|salut|coucou|hello|hey)\b')
        .hasMatch(value);
  }

  bool _isPlanning(String value) {
    const List<String> words = <String>[
      'planning',
      'organise',
      'organiser',
      'urgence',
      'urgent',
      'echeance',
      'deadline',
      'reviser',
      'revision',
      'commencer',
      'terminer',
      'premier',
      'priorite',
      'priorites',
      'tache',
      'taches',
      'ordre',
    ];
    return _tokens(value).any(words.contains);
  }

  bool _isServices(String value) {
    const List<String> words = <String>[
      'service',
      'services',
      'bibliotheque',
      'cantine',
      'restauration',
      'raccourci',
      'raccourcis',
      'lien',
      'liens',
      'site',
    ];
    return _tokens(value).any(words.contains);
  }

  bool _isInterestQuery(String value) {
    const List<String> expressions = <String>[
      'interet',
      'interets',
      'pour moi',
      'me correspond',
      'adaptes',
      'adapte',
      'recommand',
      'conseille',
      'suggestions pour moi',
    ];
    return expressions.any(value.contains);
  }

  bool _isEventQuery(String value) {
    const List<String> expressions = <String>[
      'evenement',
      'evenements',
      'agenda',
      'activite',
      'activites',
      'sortie',
      'quoi faire',
      'programme',
      'trouve moi',
      'cherche moi',
      'culturel',
      'sportif',
      'sport',
      'culture',
      'social',
      'festival',
      'atelier',
      'conference',
      'yoga',
      'football',
      'musique',
      'expo',
      'technolog',
      'informatique',
      'numerique',
      ' ia ',
      'flutter',
      'cette semaine',
      'aujourd hui',
      'demain',
      'week end',
    ];
    final String padded = ' $value ';
    return expressions.any(padded.contains);
  }

  bool _isCapabilities(String value) {
    const List<String> expressions = <String>[
      'que peux tu',
      'que sais tu',
      'comment tu',
      'comment ca marche',
      'fonctionnalite',
      'fonctionnalites',
      'capacite',
      'capacites',
      'aide moi a utiliser',
      'a quoi sers tu',
    ];
    return expressions.any(value.contains);
  }

  // ---------------------------------------------------------------------------
  // Réponses
  // ---------------------------------------------------------------------------

  AiResponse _greeting(AiContext context) {
    final String firstName = context.profile.name.trim().isEmpty
        ? ''
        : context.profile.name.trim().split(RegExp(r'\s+')).first;
    return AiResponse(
      text:
          'Bonjour${firstName.isEmpty ? '' : ' $firstName'} ! Je suis '
          'CampusBuddy AI. Je peux vous aider à trouver un événement, à '
          'l’organiser dans votre semaine et à classer vos tâches. '
          'Je travaille uniquement avec les données de l’application.',
      suggestions: _suggestions,
    );
  }

  AiResponse _capabilities(AiContext context) {
    return AiResponse(
      text:
          'Je suis un assistant local intégré à CampusBuddy. Je peux :\n'
          '• rechercher un événement par catégorie, mot-clé ou période ;\n'
          '• retenir les événements qui correspondent à vos centres d’intérêt ;\n'
          '• classer vos tâches et proposer des créneaux de révision ;\n'
          '• rappeler les services et raccourcis du campus.\n\n'
          'Je ne génère pas de réponse libre : mes réponses sont calculées à '
          'partir des événements et des tâches réellement enregistrés. '
          'Je ne réponds donc pas aux questions générales sans données '
          'vérifiables.',
      suggestions: _suggestions,
    );
  }

  AiResponse _services(AiContext context) {
    final String services = context.quickActions
        .map((action) => '• ${action.label}')
        .join('\n');
    return AiResponse(
      text:
          'Voici les raccourcis du campus disponibles dans l’application :\n'
          '$services\n\n'
          'Ils sont accessibles depuis la grille de l’accueil et ouvrent le '
          'service correspondant dans le navigateur.',
      suggestions: const <String>[
        'Événements cette semaine',
        'Événements pour mes intérêts',
        'Organise mes tâches',
      ],
    );
  }

  AiResponse _interestEvents(AiContext context, String normalized) {
    final Set<EventCategory> categories = _interestCategories(context);
    final EventCategory? explicitCategory = _categoryFrom(normalized);
    if (explicitCategory != null) {
      categories
        ..clear()
        ..add(explicitCategory);
    }

    final List<CampusEvent> matches = context.upcomingEvents
        .where((event) => categories.contains(event.category))
        .toList();

    if (matches.isEmpty) {
      return const AiResponse(
        text:
            'Je n’ai trouvé aucun événement à venir qui corresponde à vos '
            'centres d’intérêt dans les données de CampusBuddy. '
            'Je ne peux pas inventer d’événement : vous pouvez modifier vos '
            'centres d’intérêt dans le profil ou consulter tous les événements '
            'de l’accueil.',
        suggestions: <String>[
          'Voir tous les événements',
          'Événements culturels',
          'Événements cette semaine',
        ],
      );
    }

    final String interests = context.profile.interests.isEmpty
        ? 'aucun centre d’intérêt enregistré'
        : context.profile.interests.join(', ');
    final String categoryLabels = categories
        .map((category) => category.label.toLowerCase())
        .join(', ');
    return AiResponse(
      text:
          'Vos centres d’intérêt enregistrés sont : $interests. '
          'J’ai retenu les événements à venir des catégories $categoryLabels :\n\n'
          '${_eventList(matches)}\n\n'
          'Touchez un résultat pour ouvrir sa fiche détaillée.',
      events: matches,
      suggestions: const <String>[
        'Événements cette semaine',
        'Quelle tâche en premier ?',
        'Organise mes tâches',
      ],
    );
  }

  AiResponse _eventSearch(AiContext context, String normalized) {
    final EventCategory? category = _categoryFrom(normalized);
    final _TimeWindow? window = _timeWindow(normalized, context.now);
    final Set<String> keywords = _keywords(normalized);
    final bool favoritesOnly = normalized.contains('favori');

    Iterable<CampusEvent> candidates = context.upcomingEvents;
    if (category != null) {
      candidates = candidates.where((event) => event.category == category);
    }
    if (window != null) {
      candidates = candidates.where(
        (event) =>
            !event.start.isBefore(window.start) &&
            event.start.isBefore(window.end),
      );
    }
    if (favoritesOnly) {
      candidates = candidates.where((event) => event.isFavorite);
    }

    final List<CampusEvent> base = candidates.toList();
    final List<CampusEvent> keywordMatches = keywords.isEmpty
        ? const <CampusEvent>[]
        : base
              .where(
                (event) => keywords.any(
                  (keyword) => _eventMatchesKeyword(event, keyword),
                ),
              )
              .toList();

    // Un mot-clé de catégorie ne doit pas masquer une catégorie pertinente
    // (ex. « technologiques » n'apparaît pas dans les titres des ateliers).
    // En revanche, un sujet précis absent des données (ex. « natation ») ne
    // doit jamais être remplacé par un résultat sans rapport.
    final bool onlyCategoryKeywords = keywords.every(_isCategoryWord);
    final List<CampusEvent> matches = keywordMatches.isNotEmpty
        ? keywordMatches
        : onlyCategoryKeywords
        ? base
        : const <CampusEvent>[];
    final String filters = <String>[
      if (category != null) category.label.toLowerCase(),
      if (window != null) window.label,
      if (favoritesOnly) 'favoris',
    ].join(', ');

    if (matches.isEmpty) {
      return AiResponse(
        text:
            'Je n’ai trouvé aucun événement${filters.isEmpty ? '' : ' ($filters)'} '
            'dans les données de CampusBuddy. Je ne peux pas inventer '
            'd’événement : vous pouvez élargir la période, retirer le filtre '
            'de catégorie ou afficher tous les événements de l’accueil.',
        suggestions: const <String>[
          'Voir tous les événements',
          'Événements cette semaine',
          'Événements pour mes intérêts',
        ],
      );
    }

    return AiResponse(
      text:
          'J’ai trouvé ${matches.length} événement'
          '${matches.length > 1 ? 's' : ''}'
          '${filters.isEmpty ? '' : ' ($filters)'} :\n\n'
          '${_eventList(matches)}\n\n'
          'Touchez un résultat pour ouvrir sa fiche détaillée.',
      events: matches,
      suggestions: const <String>[
        'Événements pour mes intérêts',
        'Quelle tâche en premier ?',
        'Organise mes tâches',
      ],
    );
  }

  AiResponse _planning(AiContext context, String normalized) {
    final bool weekOnly = normalized.contains('semaine');
    final DateTime weekLimit = context.now.add(const Duration(days: 7));
    List<StudyTask> pending = context.pendingTasks;
    if (weekOnly) {
      pending = pending.where((task) => !task.due.isAfter(weekLimit)).toList();
    }

    if (pending.isEmpty) {
      return AiResponse(
        text: weekOnly
            ? 'Aucune tâche non terminée n’a d’échéance dans les sept prochains '
                  'jours. Votre planning immédiat est donc dégagé. '
                  'Vous pouvez ajouter une tâche depuis l’onglet Planning.'
            : 'Je n’ai trouvé aucune tâche non terminée dans votre planning. '
                  'Ajoutez une tâche depuis l’onglet Planning, puis je pourrai '
                  'la classer et proposer un créneau.',
        suggestions: const <String>[
          'Événements cette semaine',
          'Événements pour mes intérêts',
          'Services du campus',
        ],
      );
    }

    final List<StudyTask> ranked = _rankTasks(pending, context.now);
    final AiPlan plan = _buildPlan(ranked, context.now);
    final bool firstOnly =
        normalized.contains('premier') || normalized.contains('commencer');
    final String steps = ranked
        .take(5)
        .toList()
        .asMap()
        .entries
        .map(
          (entry) =>
              '${entry.key + 1}. ${entry.value.title} — '
              '${_taskReason(entry.value, context.now)}',
        )
        .join('\n');

    final String intro = firstOnly
        ? 'Commencez par « ${ranked.first.title} » : '
              '${_taskReason(ranked.first, context.now)}. '
              'Voici l’ordre complet que je recommande :'
        : 'Voici l’ordre que je recommande, du plus prioritaire au moins '
              'prioritaire :';
    return AiResponse(
      text:
          '$intro\n\n$steps\n\n'
          'La carte ci-dessous propose un créneau de 1 h 30 par tâche. '
          'Rien n’est appliqué automatiquement : consultez la proposition, '
          'puis ajoutez les créneaux si elle vous convient.',
      plan: plan,
      suggestions: const <String>[
        'Événements cette semaine',
        'Quelle tâche en premier ?',
        'Services du campus',
      ],
    );
  }

  AiResponse _fallback(AiContext context) {
    return AiResponse(
      text:
          'Je n’ai pas trouvé de réponse fiable à cette question dans les '
          'données de CampusBuddy. Je peux vous aider sur les événements, '
          'votre planning et les services du campus. Je préfère vous indiquer '
          'cette limite plutôt que d’inventer une information.',
      suggestions: _suggestions,
    );
  }

  // ---------------------------------------------------------------------------
  // Analyse des données
  // ---------------------------------------------------------------------------

  Set<EventCategory> _interestCategories(AiContext context) {
    final Set<EventCategory> categories = <EventCategory>{};
    for (final String interest in context.profile.interests) {
      final String value = normalizeFrench(interest);
      if (value.contains('sport')) categories.add(EventCategory.sport);
      if (value.contains('lecture') || value.contains('projet')) {
        categories.add(EventCategory.study);
      }
      if (value.contains('culture')) categories.add(EventCategory.culture);
      if (value.contains('social')) categories.add(EventCategory.social);
    }
    return categories.isEmpty ? EventCategory.values.toSet() : categories;
  }

  EventCategory? _categoryFrom(String value) {
    final Set<String> tokens = _tokens(value);
    if (tokens.any(_sportWords.contains)) return EventCategory.sport;
    if (tokens.any(_cultureWords.contains)) return EventCategory.culture;
    if (tokens.any(_studyWords.contains)) return EventCategory.study;
    if (tokens.any(_socialWords.contains)) return EventCategory.social;
    return null;
  }

  _TimeWindow? _timeWindow(String value, DateTime now) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    if (value.contains('aujourd hui')) {
      return _TimeWindow(
        today,
        today.add(const Duration(days: 1)),
        'aujourd’hui',
      );
    }
    if (value.contains('demain')) {
      final DateTime tomorrow = today.add(const Duration(days: 1));
      return _TimeWindow(
        tomorrow,
        tomorrow.add(const Duration(days: 1)),
        'demain',
      );
    }
    if (value.contains('cette semaine') || value.contains('semaine')) {
      return _TimeWindow(
        today,
        today.add(const Duration(days: 7)),
        'cette semaine',
      );
    }
    if (value.contains('week end')) {
      final int daysUntilSaturday = (DateTime.saturday - today.weekday) % 7;
      final DateTime saturday = today.add(Duration(days: daysUntilSaturday));
      return _TimeWindow(
        saturday,
        saturday.add(const Duration(days: 2)),
        'ce week-end',
      );
    }
    if (value.contains('ce mois')) {
      final DateTime nextMonth = DateTime(now.year, now.month + 1, 1);
      return _TimeWindow(today, nextMonth, 'ce mois-ci');
    }
    return null;
  }

  Set<String> _keywords(String value) {
    return _tokens(value)
        .where(
          (token) =>
              token.length >= 3 &&
              !_stopWords.contains(token) &&
              !_timeWords.contains(token),
        )
        .toSet();
  }

  bool _isCategoryWord(String token) =>
      _sportWords.contains(token) ||
      _cultureWords.contains(token) ||
      _studyWords.contains(token) ||
      _socialWords.contains(token);

  bool _eventMatchesKeyword(CampusEvent event, String keyword) {
    final String haystack = normalizeFrench(
      '${event.title} ${event.description} ${event.location} '
      '${event.tags.join(' ')}',
    );
    return _tokens(haystack).any(
      (token) =>
          token == keyword ||
          (keyword.length >= 4 && token.startsWith(keyword)) ||
          (token.length >= 4 && keyword.startsWith(token)),
    );
  }

  List<StudyTask> _rankTasks(List<StudyTask> tasks, DateTime now) {
    final List<StudyTask> ranked = List<StudyTask>.of(tasks)
      ..sort((StudyTask a, StudyTask b) {
        final int byScore = _taskScore(b, now).compareTo(_taskScore(a, now));
        if (byScore != 0) return byScore;
        return a.due.compareTo(b.due);
      });
    return ranked;
  }

  int _taskScore(StudyTask task, DateTime now) {
    int score = switch (task.priority) {
      TaskPriority.low => 10,
      TaskPriority.medium => 22,
      TaskPriority.urgent => 38,
    };
    final int hours = task.due.difference(now).inHours;
    if (hours < 0) {
      score += 60;
    } else if (hours <= 24) {
      score += 30;
    } else if (hours <= 72) {
      score += 20;
    } else if (hours <= 168) {
      score += 10;
    }
    return score;
  }

  AiPlan _buildPlan(List<StudyTask> ranked, DateTime now) {
    final List<AiPlanItem> items = <AiPlanItem>[];
    final Set<String> usedSlots = <String>{};
    DateTime cursor = now;

    for (final StudyTask task in ranked.take(5)) {
      DateTime slot = DateTime(cursor.year, cursor.month, cursor.day, 18);
      if (!slot.isAfter(now.add(const Duration(minutes: 30)))) {
        final DateTime tomorrow = cursor.add(const Duration(days: 1));
        slot = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 18);
      }
      if (slot.isAfter(task.due)) {
        final DateTime earlier = task.due.subtract(const Duration(hours: 2));
        if (earlier.isAfter(now)) slot = earlier;
      }
      while (usedSlots.contains(slot.toIso8601String())) {
        slot = slot.add(const Duration(minutes: 90));
      }
      usedSlots.add(slot.toIso8601String());
      items.add(
        AiPlanItem(task: task, slot: slot, reason: _taskReason(task, now)),
      );
      cursor = DateTime(
        slot.year,
        slot.month,
        slot.day,
      ).add(const Duration(days: 1));
    }

    return AiPlan(
      summary:
          '${items.length} créneau${items.length > 1 ? 'x' : ''} de 1 h 30, '
          'dans l’ordre recommandé. Votre planning actuel reste inchangé.',
      items: items,
    );
  }

  String _taskReason(StudyTask task, DateTime now) {
    final int hours = task.due.difference(now).inHours;
    final String due;
    if (hours < 0) {
      final int days = -hours ~/ 24;
      due = days <= 0
          ? 'échéance dépassée'
          : 'échéance dépassée de $days jour${days > 1 ? 's' : ''}';
    } else if (hours < 24) {
      due = 'échéance aujourd’hui';
    } else if (hours < 48) {
      due = 'échéance demain';
    } else {
      final int days = (hours / 24).ceil();
      due = 'échéance dans $days jours';
    }
    final String priority = switch (task.priority) {
      TaskPriority.urgent => 'priorité urgente',
      TaskPriority.medium => 'priorité moyenne',
      TaskPriority.low => 'priorité faible',
    };
    return '$priority, $due';
  }

  String _eventList(List<CampusEvent> events) {
    return events
        .map(
          (event) =>
              '• ${event.title} — ${formatShortDate(event.start)} · '
              '${event.location}',
        )
        .join('\n');
  }

  Set<String> _tokens(String value) => value.split(' ').toSet();
}

class _TimeWindow {
  const _TimeWindow(this.start, this.end, this.label);

  final DateTime start;
  final DateTime end;
  final String label;
}

/// Normalise une chaîne française : minuscules, accents retirés, ponctuation
/// remplacée par des espaces. Utilisé par la recherche et les tests.
String normalizeFrench(String value) {
  final StringBuffer buffer = StringBuffer();
  for (final int rune in value.toLowerCase().runes) {
    final String character = String.fromCharCode(rune);
    buffer.write(LocalAiService._accents[character] ?? character);
  }
  return buffer
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
