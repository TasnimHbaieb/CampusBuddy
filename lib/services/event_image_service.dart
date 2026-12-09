import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

/// Taille maximale acceptée pour une illustration d'événement (5 Mo).
const int maxEventImageBytes = 5 * 1024 * 1024;

/// Types de fichiers proposés dans le sélecteur natif.
///
/// `extensions` sert aux plateformes de bureau et au web, `mimeTypes` au
/// sélecteur Android : les deux sont fournis pour obtenir le bon filtre
/// partout.
const XTypeGroup eventImageTypeGroup = XTypeGroup(
  label: 'Images',
  extensions: <String>['png', 'jpg', 'jpeg', 'webp'],
  mimeTypes: <String>['image/png', 'image/jpeg', 'image/webp'],
);

/// Ouvre le sélecteur de fichiers du système et retourne les octets de
/// l'image choisie, ou `null` si l'administrateur annule.
Future<Uint8List?> pickEventImageFromDevice() async {
  final XFile? file = await openFile(
    acceptedTypeGroups: <XTypeGroup>[eventImageTypeGroup],
  );
  if (file == null) return null;
  return file.readAsBytes();
}

/// Valide le contenu d'une image importée avant de l'associer à un événement.
///
/// Retourne `null` si le fichier est utilisable, sinon un message lisible par
/// l'administrateur. La signature binaire est vérifiée : un fichier renommé
/// `.png` mais contenant autre chose est refusé.
String? validateEventImageBytes(Uint8List bytes) {
  if (bytes.isEmpty) {
    return 'Le fichier image est vide.';
  }
  if (bytes.length > maxEventImageBytes) {
    return 'Image trop lourde : 5 Mo maximum.';
  }
  if (!_isPng(bytes) && !_isJpeg(bytes) && !_isWebp(bytes)) {
    return 'Format non pris en charge. Utilisez une image PNG, JPG ou WebP.';
  }
  return null;
}

bool _isPng(Uint8List bytes) =>
    bytes.length >= 8 &&
    bytes[0] == 0x89 &&
    bytes[1] == 0x50 &&
    bytes[2] == 0x4E &&
    bytes[3] == 0x47 &&
    bytes[4] == 0x0D &&
    bytes[5] == 0x0A &&
    bytes[6] == 0x1A &&
    bytes[7] == 0x0A;

bool _isJpeg(Uint8List bytes) =>
    bytes.length >= 3 &&
    bytes[0] == 0xFF &&
    bytes[1] == 0xD8 &&
    bytes[2] == 0xFF;

bool _isWebp(Uint8List bytes) =>
    bytes.length >= 12 &&
    bytes[0] == 0x52 && // R
    bytes[1] == 0x49 && // I
    bytes[2] == 0x46 && // F
    bytes[3] == 0x46 && // F
    bytes[8] == 0x57 && // W
    bytes[9] == 0x45 && // E
    bytes[10] == 0x42 && // B
    bytes[11] == 0x50; // P
