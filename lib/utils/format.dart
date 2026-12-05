const List<String> _months = <String>[
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];

const List<String> _weekDays = <String>[
  'lun.',
  'mar.',
  'mer.',
  'jeu.',
  'ven.',
  'sam.',
  'dim.',
];

/// Heure au format `HHhMM`, sans dépendance d'initialisation de locale.
String _time(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}h'
    '${date.minute.toString().padLeft(2, '0')}';

/// Formatage français court, sans dépendance d'initialisation de locale.
String formatShortDate(DateTime date) {
  final String day = _weekDays[date.weekday - 1];
  return '$day ${date.day} ${_months[date.month - 1]} · ${_time(date)}';
}

String formatLongDate(DateTime date) {
  final String day = _weekDays[date.weekday - 1];
  return '${day[0].toUpperCase()}${day.substring(1)} ${date.day} '
      '${_months[date.month - 1]} ${date.year} à ${_time(date)}';
}

String formatDueDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} · ${_time(date)}';

/// Date courte sans heure, utilisée dans les résumés (bannière, échéances).
String formatDayMonth(DateTime date) =>
    '${date.day} ${_months[date.month - 1]}';
