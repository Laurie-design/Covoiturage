import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ApiException implements Exception {
  ApiException(this.message, [this.statut]);
  final String message;
  final int? statut;
}

class Api {
  static const _configuree = String.fromEnvironment('API_URL');
  static const _stockage = FlutterSecureStorage();

  static String get _base {
    if (kReleaseMode) {
      if (!_configuree.startsWith('https://')) {
        throw ApiException('Serveur non sécurisé ou absent');
      }
      return _configuree;
    }
    if (_configuree.isNotEmpty) return _configuree;
    // Depuis l'émulateur Android, 10.0.2.2 désigne le PC.
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return 'http://${android ? '10.0.2.2' : '127.0.0.1'}:8000/api';
  }

  static Future<Map<String, dynamic>> _appel(
    String chemin, {
    Map<String, Object>? corps,
    bool post = true,
  }) async {
    final jeton = await _stockage.read(key: 'token');
    final entetes = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (jeton != null) 'Authorization': 'Bearer $jeton',
    };
    final url = Uri.parse('$_base/$chemin');

    final http.Response reponse;
    try {
      reponse =
          await (post
                  ? http.post(
                      url,
                      headers: entetes,
                      body: jsonEncode(corps ?? {}),
                    )
                  : http.get(url, headers: entetes))
              .timeout(const Duration(seconds: 15));
    } on Exception {
      throw ApiException('Pas de connexion');
    }

    return _lire(reponse);
  }

  static Map<String, dynamic> _lire(http.Response reponse) {
    final statut = reponse.statusCode;
    if (statut == 429) {
      throw ApiException("Trop d'essais. Patientez.", statut);
    }

    Map<String, dynamic> donnees = {};
    if (reponse.body.isNotEmpty) {
      try {
        donnees = jsonDecode(reponse.body) as Map<String, dynamic>;
      } on FormatException {
        throw ApiException('Erreur du serveur', statut);
      }
    }

    // Ces erreurs portent un message en français écrit par le serveur.
    if (const [403, 409, 422].contains(statut)) {
      throw ApiException(
        donnees['message'] as String? ?? 'Saisie invalide',
        statut,
      );
    }
    if (statut >= 400) throw ApiException('Erreur du serveur', statut);
    return donnees;
  }

  static Future<Map<String, dynamic>> _session(
    String chemin,
    Map<String, String> corps,
  ) async {
    final donnees = await _appel(chemin, corps: corps);
    await _stockage.write(key: 'token', value: donnees['token'] as String);
    return donnees['user'] as Map<String, dynamic>;
  }

  /// Renvoie le jeton de vérification à présenter avec le code SMS.
  static Future<String> inscrire(
    String prenom,
    String nom,
    String telephone,
    String motDePasse,
  ) async {
    final donnees = await _appel(
      'auth/register',
      corps: {
        'first_name': prenom,
        'last_name': nom,
        'phone': telephone,
        'password': motDePasse,
      },
    );
    return donnees['verification_token'] as String;
  }

  static Future<Map<String, dynamic>> confirmer(String jeton, String code) =>
      _session('auth/register/verify', {
        'verification_token': jeton,
        'code': code,
      });

  static Future<void> renvoyerCode(String jeton) =>
      _appel('auth/otp/resend', corps: {'verification_token': jeton});

  static Future<Map<String, dynamic>> connecter(
    String telephone,
    String motDePasse,
  ) => _session('auth/login', {'phone': telephone, 'password': motDePasse});

  static Future<String> motDePasseOublie(String telephone) async {
    final donnees = await _appel(
      'auth/password/forgot',
      corps: {'phone': telephone},
    );
    return donnees['verification_token'] as String;
  }

  static Future<void> reinitialiser(
    String jeton,
    String code,
    String motDePasse,
  ) async {
    await _session('auth/password/reset', {
      'verification_token': jeton,
      'code': code,
      'password': motDePasse,
    });
    // La maquette renvoie à la connexion : on ferme la session ouverte.
    await deconnecter();
  }

  static Future<List<Map<String, dynamic>>> trajets({
    required String depart,
    required String arrivee,
    required DateTime date,
    required int places,
    required String tri,
    required bool clim,
  }) async {
    final requete = Uri(
      queryParameters: {
        'from': depart,
        'to': arrivee,
        'date': date.toIso8601String().substring(0, 10),
        'seats': '$places',
        'sort': tri,
        if (clim) 'ac': '1',
      },
    ).query;
    final donnees = await _appel('trips?$requete', post: false);
    return (donnees['trips'] as List).cast<Map<String, dynamic>>();
  }

  /// Réservations payées : à venir, ou passées si `passes`.
  static Future<List<Map<String, dynamic>>> reservations({
    required bool passes,
  }) async {
    final donnees = await _appel(
      'bookings?period=${passes ? 'past' : 'upcoming'}',
      post: false,
    );
    return (donnees['bookings'] as List).cast<Map<String, dynamic>>();
  }

  static Future<void> noter({
    required int reservation,
    required int note,
    required List<String> tags,
    required String commentaire,
  }) async {
    await _appel(
      'bookings/$reservation/review',
      corps: {
        'rating': note,
        'tags': tags,
        if (commentaire.isNotEmpty) 'comment': commentaire,
      },
    );
  }

  /// Trajets publiés par le conducteur.
  static Future<List<Map<String, dynamic>>> trajetsConducteur({
    required bool passes,
  }) async {
    final donnees = await _appel(
      'driver/trips?period=${passes ? 'past' : 'upcoming'}',
      post: false,
    );
    return (donnees['trips'] as List).cast<Map<String, dynamic>>();
  }

  static Future<Map<String, dynamic>> detailConducteur(int id) async {
    final donnees = await _appel('driver/trips/$id', post: false);
    return donnees['trip'] as Map<String, dynamic>;
  }

  /// Vérifie le code montré par un passager.
  static Future<Map<String, dynamic>> verifierCode(
    int trajet,
    String code,
  ) async {
    final donnees = await _appel(
      'driver/trips/$trajet/verify',
      corps: {'code': code.trim()},
    );
    return donnees['passenger'] as Map<String, dynamic>;
  }

  /// Publie un trajet (conducteur aux trois documents validés).
  static Future<void> publier(Map<String, Object> trajet) async {
    await _appel('trips', corps: trajet);
  }

  static Future<Map<String, dynamic>> profil() async {
    final donnees = await _appel('profile', post: false);
    return donnees['profile'] as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> trajet(int id) =>
      _appel('trips/$id', post: false);

  /// Réserve et paie un trajet. `cle` rend l'appel sans danger s'il est répété.
  static Future<Map<String, dynamic>> reserver({
    required int trajet,
    required String moyen,
    required String telephone,
    required int places,
    required String cle,
  }) async {
    final donnees = await _appel(
      'trips/$trajet/bookings',
      corps: {
        'method': moyen,
        'payer_phone': telephone,
        'seats': places,
        'idempotency_key': cle,
      },
    );
    return donnees['booking'] as Map<String, dynamic>;
  }

  /// Statut de chaque document : missing, pending, approved ou rejected.
  static Future<Map<String, dynamic>> verifications() async {
    final donnees = await _appel('verifications', post: false);
    return donnees['verifications'] as Map<String, dynamic>;
  }

  static Future<void> envoyerIdentite(Map<String, XFile> photos) =>
      envoyerDocument('identity', photos: photos);

  /// Envoie un document (identity, license ou vehicle) avec ses photos.
  static Future<void> envoyerDocument(
    String type, {
    required Map<String, XFile> photos,
    Map<String, String> champs = const {},
  }) async {
    final requete = http.MultipartRequest(
      'POST',
      Uri.parse('$_base/verifications/$type'),
    );
    requete.fields.addAll(champs);
    final jeton = await _stockage.read(key: 'token');
    requete.headers['Accept'] = 'application/json';
    if (jeton != null) requete.headers['Authorization'] = 'Bearer $jeton';

    for (final MapEntry(:key, :value) in photos.entries) {
      requete.files.add(
        http.MultipartFile.fromBytes(
          key,
          await value.readAsBytes(),
          filename: '$key.jpg',
        ),
      );
    }

    final http.Response reponse;
    try {
      reponse = await http.Response.fromStream(
        await requete.send().timeout(const Duration(seconds: 60)),
      );
    } on Exception {
      throw ApiException('Pas de connexion');
    }
    _lire(reponse);
  }

  /// Utilisateur de la session enregistrée, ou null.
  static Future<Map<String, dynamic>?> moi() async {
    try {
      if (await _stockage.read(key: 'token') == null) return null;
      final donnees = await _appel('me', post: false);
      return donnees['user'] as Map<String, dynamic>;
    } on ApiException catch (e) {
      // Jeton expiré ou révoqué : on l'efface.
      if (e.statut == 401) await _stockage.delete(key: 'token');
      return null;
    }
  }

  static Future<void> deconnecter() async {
    try {
      await _appel('auth/logout');
    } on ApiException {
      // Hors ligne : on oublie quand même le jeton sur l'appareil.
    }
    await _stockage.delete(key: 'token');
  }
}
