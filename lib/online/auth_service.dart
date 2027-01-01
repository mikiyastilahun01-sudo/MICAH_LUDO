import 'dart:convert';
import 'package:http/http.dart' as http;
import '../data/game_store.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => 'AuthException: $message';
}

class AuthService {
  static Uri _signUpUri(String apiKey) => Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$apiKey',
      );

  static Uri _signInUri(String apiKey) => Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$apiKey',
      );

  static Uri _refreshUri(String apiKey) => Uri.parse(
        'https://securetoken.googleapis.com/v1/token?key=$apiKey',
      );

  /// ሕጋዊ Firebase ID Token ይመልሳል። Web API Key ገና ካልተገባ null ይመልሳል።
  static Future<String?> getValidIdToken() async {
    if (!GameStore.hasFirebaseAuthConfig) return null;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (GameStore.isAuthenticated && nowMs < GameStore.authExpiresAtMs - 60000) {
      return GameStore.authIdToken;
    }

    if (GameStore.authRefreshToken.isNotEmpty) {
      try {
        return await refreshIdToken();
      } catch (_) {
        // Refresh ካልተሳካ አዲስ Anonymous Session ፍጠር
      }
    }

    return signInAnonymously();
  }

  static Future<String> signInAnonymously() async {
    final apiKey = GameStore.firebaseWebApiKey.trim();
    if (apiKey.isEmpty) {
      throw AuthException('Firebase Web API Key is not configured.');
    }

    final res = await http
        .post(
          _signUpUri(apiKey),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'returnSecureToken': true}),
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw AuthException('Anonymous sign-in failed (HTTP ${res.statusCode}).');
    }

    final data = Map<String, dynamic>.from(jsonDecode(res.body));
    final uid = (data['localId'] ?? '').toString();
    final idToken = (data['idToken'] ?? '').toString();
    final refreshToken = (data['refreshToken'] ?? '').toString();
    final expiresSec = int.tryParse((data['expiresIn'] ?? '3600').toString()) ?? 3600;

    if (uid.isEmpty || idToken.isEmpty) {
      throw AuthException('Invalid auth payload returned by Firebase.');
    }

    await GameStore.setAuthSession(
      uid: uid,
      idToken: idToken,
      refreshToken: refreshToken,
      expiresAtMs: DateTime.now().millisecondsSinceEpoch + (expiresSec * 1000),
    );
    return idToken;
  }

  static Future<String> refreshIdToken() async {
    final apiKey = GameStore.firebaseWebApiKey.trim();
    if (apiKey.isEmpty || GameStore.authRefreshToken.isEmpty) {
      throw AuthException('Missing API key or refresh token.');
    }

    final res = await http
        .post(
          _refreshUri(apiKey),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {
            'grant_type': 'refresh_token',
            'refresh_token': GameStore.authRefreshToken,
          },
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw AuthException('Token refresh failed (HTTP ${res.statusCode}).');
    }

    final data = Map<String, dynamic>.from(jsonDecode(res.body));
    final uid = (data['user_id'] ?? GameStore.authUid).toString();
    final idToken = (data['id_token'] ?? '').toString();
    final refreshToken = (data['refresh_token'] ?? GameStore.authRefreshToken).toString();
    final expiresSec = int.tryParse((data['expires_in'] ?? '3600').toString()) ?? 3600;

    if (idToken.isEmpty) {
      throw AuthException('Refresh returned empty token.');
    }

    await GameStore.setAuthSession(
      uid: uid,
      idToken: idToken,
      refreshToken: refreshToken,
      expiresAtMs: DateTime.now().millisecondsSinceEpoch + (expiresSec * 1000),
    );
    return idToken;
  }

  /// ለወደፊት Ranked Accounts ዝግጁ የሆነ Email/Password Login
  static Future<String> signInWithEmail(String email, String password) async {
    final apiKey = GameStore.firebaseWebApiKey.trim();
    if (apiKey.isEmpty) throw AuthException('Missing Firebase Web API Key.');

    final res = await http
        .post(
          _signInUri(apiKey),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': email.trim(),
            'password': password,
            'returnSecureToken': true,
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw AuthException('Email sign-in failed (HTTP ${res.statusCode}).');
    }

    final data = Map<String, dynamic>.from(jsonDecode(res.body));
    final uid = (data['localId'] ?? '').toString();
    final idToken = (data['idToken'] ?? '').toString();
    final refreshToken = (data['refreshToken'] ?? '').toString();
    final expiresSec = int.tryParse((data['expiresIn'] ?? '3600').toString()) ?? 3600;

    await GameStore.setAuthSession(
      uid: uid,
      idToken: idToken,
      refreshToken: refreshToken,
      expiresAtMs: DateTime.now().millisecondsSinceEpoch + (expiresSec * 1000),
    );
    return idToken;
  }
}
