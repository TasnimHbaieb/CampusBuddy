import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Hachage et vérification des mots de passe **sans jamais stocker le clair**.
///
/// Le format persisté est `pbkdf2_sha256$itérations$sel$empreinte`, avec un sel
/// aléatoire par compte. PBKDF2-HMAC-SHA256 est volontairement coûteux : une
/// fuite de la base ne donne pas directement les mots de passe.
abstract final class PasswordHasher {
  static const String algorithm = 'pbkdf2_sha256';
  static const int iterationCount = 20000;
  static const int _saltLength = 16;
  static const int _keyLength = 32;

  static String hash(String password, {int? iterations, List<int>? salt}) {
    final int rounds = iterations ?? iterationCount;
    final List<int> saltBytes = salt ?? _randomBytes(_saltLength);
    final List<int> derived = _pbkdf2(
      utf8.encode(password),
      saltBytes,
      rounds,
      _keyLength,
    );
    return '$algorithm\$$rounds\$${base64Encode(saltBytes)}'
        '\$${base64Encode(derived)}';
  }

  static bool verify(String password, String? stored) {
    if (stored == null || stored.isEmpty) return false;
    final List<String> parts = stored.split(r'$');
    if (parts.length != 4 || parts.first != algorithm) return false;
    final int? rounds = int.tryParse(parts[1]);
    if (rounds == null || rounds <= 0) return false;
    late final List<int> salt;
    late final List<int> expected;
    try {
      salt = base64Decode(parts[2]);
      expected = base64Decode(parts[3]);
    } on FormatException {
      return false;
    }
    final List<int> actual = _pbkdf2(
      utf8.encode(password),
      salt,
      rounds,
      expected.length,
    );
    return _constantTimeEquals(actual, expected);
  }

  static List<int> _randomBytes(int length) {
    final Random random = Random.secure();
    return List<int>.generate(length, (_) => random.nextInt(256));
  }

  /// PBKDF2 (RFC 2898) avec HMAC-SHA256.
  static List<int> _pbkdf2(
    List<int> password,
    List<int> salt,
    int iterations,
    int keyLength,
  ) {
    final Hmac hmac = Hmac(sha256, password);
    const int digestLength = 32;
    final int blockCount = (keyLength + digestLength - 1) ~/ digestLength;
    final BytesBuilder output = BytesBuilder(copy: false);

    for (int block = 1; block <= blockCount; block++) {
      final List<int> blockIndex = <int>[
        (block >> 24) & 0xff,
        (block >> 16) & 0xff,
        (block >> 8) & 0xff,
        block & 0xff,
      ];
      List<int> u = hmac.convert(<int>[...salt, ...blockIndex]).bytes;
      final List<int> t = List<int>.of(u);
      for (int round = 1; round < iterations; round++) {
        u = hmac.convert(u).bytes;
        for (int i = 0; i < t.length; i++) {
          t[i] ^= u[i];
        }
      }
      output.add(t);
    }

    return output.takeBytes().sublist(0, keyLength);
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    int difference = 0;
    for (int i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }
    return difference == 0;
  }
}

/// Règles minimales appliquées aux mots de passe créés ou réinitialisés.
abstract final class PasswordPolicy {
  static const int minLength = 8;

  /// Retourne `null` si le mot de passe est acceptable, sinon le message à
  /// afficher à l'utilisateur.
  static String? validate(String? value) {
    final String password = value?.trim() ?? '';
    if (password.length < minLength) {
      return 'Le mot de passe doit contenir au moins $minLength caractères.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(password)) {
      return 'Le mot de passe doit contenir au moins une lettre.';
    }
    if (!RegExp(r'[0-9]').hasMatch(password)) {
      return 'Le mot de passe doit contenir au moins un chiffre.';
    }
    const Set<String> weak = <String>{
      'password',
      'motdepasse',
      'campusbuddy',
      '12345678',
      'azertyui',
      'qwertyui',
    };
    if (weak.contains(password.toLowerCase())) {
      return 'Ce mot de passe est trop courant. Choisissez-en un autre.';
    }
    return null;
  }
}
