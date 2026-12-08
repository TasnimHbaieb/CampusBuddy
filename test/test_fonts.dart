import 'dart:io';

import 'package:flutter/services.dart';

/// Charge les vraies polices de l'application et les icônes Material dans
/// l'environnement de test. Sans cela, Flutter utilise la police de test
/// « Ahem » (ou une police système de secours) et le texte des captures golden
/// ne correspond pas au rendu réel.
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

  Future<ByteData> readAsset(String assetPath) async {
    final File file = File(assetPath);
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

  // Polices déclarées dans pubspec.yaml : le rendu des tests (et des captures
  // golden) doit être identique à celui de l'application.
  final FontLoader plusJakartaSans = FontLoader('PlusJakartaSans')
    ..addFont(readAsset('assets/fonts/PlusJakartaSans-Regular.ttf'))
    ..addFont(readAsset('assets/fonts/PlusJakartaSans-Medium.ttf'))
    ..addFont(readAsset('assets/fonts/PlusJakartaSans-SemiBold.ttf'))
    ..addFont(readAsset('assets/fonts/PlusJakartaSans-Bold.ttf'));

  final FontLoader poppins = FontLoader('Poppins')
    ..addFont(readAsset('assets/fonts/Poppins-SemiBold.ttf'))
    ..addFont(readAsset('assets/fonts/Poppins-Bold.ttf'))
    ..addFont(readAsset('assets/fonts/Poppins-ExtraBold.ttf'));

  final FontLoader icons = FontLoader('MaterialIcons')
    ..addFont(readFont('materialicons-regular.otf'));

  await Future.wait(<Future<void>>[
    roboto.load(),
    plusJakartaSans.load(),
    poppins.load(),
    icons.load(),
  ]);
}
