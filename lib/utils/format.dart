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

/// Formatage français court, sans dépendance d'initialisation de locale.
String formatShortDate(DateTime date) {
  final String day = _weekDays[date.weekday - 1];
  final String hour = date.hour.toString().padLeft(2, '0');
  final String minute = date.minute.toString().padLeft(2, '0');
  return '$day ${date.day} ${_months[date.month - 1]} · ${hour}h$minute';
}

String formatLongDate(DateTime date) {
  final String day = _weekDays[date.weekday - 1];
  final String hour = date.hour.toString().padLeft(2, '0');
  final String minute = date.minute.toString().padLeft(2, '0');
  return '${day[0].toUpperCase()}${day.substring(1)} ${date.day} ${_months[date.month - 1]} ${date.year} à ${hour}h$minute';
}

String formatDueDate(DateTime date) {
  return '${date.day} ${_months[date.month - 1]} · ${date.hour.toString().padLeft(2, '0')}h${date.minute.toString().padLeft(2, '0')}';
}
