import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/student_profile.dart';
import 'package:campus_buddy/services/platform_services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalisation des liens', () {
    test('accepte un lien HTTPS complet', () {
      final Uri? uri = PlatformServices.normalizeWebUri(
        'https://escs.rnu.tn/fr',
      );
      expect(uri, isNotNull);
      expect(uri!.scheme, 'https');
      expect(uri.host, 'escs.rnu.tn');
    });

    test('ajoute https:// quand le schéma manque', () {
      final Uri? uri = PlatformServices.normalizeWebUri('escs.rnu.tn/fr');
      expect(uri, isNotNull);
      expect(uri.toString(), 'https://escs.rnu.tn/fr');
    });

    test('ignore les espaces autour du lien', () {
      final Uri? uri = PlatformServices.normalizeWebUri(
        '  https://escs.rnu.tn/fr  ',
      );
      expect(uri.toString(), 'https://escs.rnu.tn/fr');
    });

    test('refuse un lien vide ou sans hôte', () {
      expect(PlatformServices.normalizeWebUri(null), isNull);
      expect(PlatformServices.normalizeWebUri('   '), isNull);
      expect(PlatformServices.normalizeWebUri(''), isNull);
    });

    test('refuse les schémas non web', () {
      expect(PlatformServices.normalizeWebUri('javascript:alert(1)'), isNull);
      expect(PlatformServices.normalizeWebUri('file:///etc/passwd'), isNull);
      expect(PlatformServices.normalizeWebUri('intent://scan'), isNull);
    });
  });

  group('ouverture des services', () {
    test('un lien vide est refusé sans appeler la plateforme', () async {
      expect(await PlatformServices.openUrl(''), isFalse);
      expect(await PlatformServices.openUrl('   '), isFalse);
    });

    test('une recherche de carte vide est refusée', () async {
      expect(await PlatformServices.openMap(''), isFalse);
    });
  });

  group('liens de démonstration', () {
    test('le site du campus est une URL HTTPS valide', () {
      final Uri? uri = PlatformServices.normalizeWebUri(MockData.campusSite);
      expect(uri, isNotNull);
      expect(uri!.scheme, 'https');
    });

    test('les actions rapides pointent vers des sites HTTPS', () {
      for (final QuickAction action in MockData.quickActions) {
        final Uri? uri = PlatformServices.normalizeWebUri(action.url);
        expect(uri, isNotNull, reason: 'Lien invalide pour ${action.label}');
        expect(
          uri!.scheme,
          'https',
          reason: 'HTTPS attendu pour ${action.label}',
        );
        expect(uri.host, isNotEmpty);
      }
    });

    test('chaque événement possède un lien web valide', () {
      for (final CampusEvent event in MockData.events) {
        final Uri? uri = PlatformServices.normalizeWebUri(event.url);
        expect(uri, isNotNull, reason: 'Lien manquant pour ${event.title}');
        expect(uri!.scheme, 'https');
      }
    });

    test('les liens de démonstration ciblent l’ESC Sfax', () {
      final Uri? campus = PlatformServices.normalizeWebUri(MockData.campusSite);
      expect(campus?.host, 'escs.rnu.tn');
      for (final QuickAction action in MockData.quickActions) {
        final Uri uri = Uri.parse(action.url);
        expect(uri.host, 'escs.rnu.tn', reason: action.label);
      }
      for (final CampusEvent event in MockData.events) {
        final Uri uri = Uri.parse(event.url!);
        expect(uri.host, 'escs.rnu.tn', reason: event.title);
      }
    });

    test('aucun lien ne renvoie vers le site factice univ.fr', () {
      final Iterable<String?> urls = <String?>[
        MockData.campusSite,
        ...MockData.quickActions.map((QuickAction action) => action.url),
        ...MockData.events.map((CampusEvent event) => event.url),
      ];
      for (final String? url in urls) {
        expect(url, isNot(contains('univ.fr')));
      }
    });
  });
}
