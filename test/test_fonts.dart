import 'dart:io';

import 'package:flutter/services.dart';

/// Charge les vraies polices Roboto et MaterialIcons dans l'environnement de
/// test. Sans cela, Flutter utilise la police de test « Ahem » et le texte des
/// captures golden apparaît sous forme de rectangles pleins.
Future<void> loadTestFonts() async {
  final String flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ?? r'C:\flutter';
  final String fontDirectory =
      '$flutterRoot/bin/cache/artifacts/material_fonts';

  Future<ByteData> readFont(String fileName) async {
    final File file = File('$fontDirectory/$fileName');
    if (!file.existsSync()) {
      throw StateError('Police introuvable : ${file.path}');
    }
    return ByteData.sublistView(await file.readAsBytes());
  }

  final FontLoader roboto = FontLoader('Roboto')
    ..addFont(readFont('roboto-regular.ttf'))
    ..addFont(readFont('roboto-medium.ttf'))
    ..addFont(readFont('roboto-bold.ttf'))
    ..addFont(readFont('roboto-italic.ttf'));

  final FontLoader icons = FontLoader('MaterialIcons')
    ..addFont(readFont('materialicons-regular.otf'));

  await Future.wait(<Future<void>>[roboto.load(), icons.load()]);
}
