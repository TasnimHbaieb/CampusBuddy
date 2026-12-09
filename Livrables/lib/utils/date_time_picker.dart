import 'package:flutter/material.dart';

/// Ouvre les sélecteurs de date puis d'heure et combine le résultat.
///
/// Retourne `null` si l'utilisateur annule la date ou ferme l'heure.
Future<DateTime?> pickDateTime(
  BuildContext context,
  DateTime initial, {
  String dateHelp = 'Choisir l’échéance',
  String timeHelp = 'Choisir l’heure',
  DateTime? firstDate,
  DateTime? lastDate,
}) async {
  final DateTime now = DateTime.now();
  final DateTime? date = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: firstDate ?? DateTime(now.year - 1),
    lastDate: lastDate ?? DateTime(now.year + 2),
    helpText: dateHelp,
    cancelText: 'Annuler',
    confirmText: 'Valider',
  );
  if (date == null || !context.mounted) return null;
  final TimeOfDay? time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
    helpText: timeHelp,
    cancelText: 'Annuler',
    confirmText: 'Valider',
  );
  if (!context.mounted) return null;
  return DateTime(
    date.year,
    date.month,
    date.day,
    time?.hour ?? initial.hour,
    time?.minute ?? initial.minute,
  );
}
