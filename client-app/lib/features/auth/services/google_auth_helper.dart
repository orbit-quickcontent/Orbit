import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

const String kOrbitGoogleServerClientId =
    '753333113627-4lbfu2006cghbdrc21rla0b78cj37a4d.apps.googleusercontent.com';

class OrbitGoogleAccountResult {
  final String email;
  final String displayName;
  final String? photoUrl;
  final String? idToken;

  const OrbitGoogleAccountResult({
    required this.email,
    required this.displayName,
    this.photoUrl,
    this.idToken,
  });
}

class OrbitGoogleSignInException implements Exception {
  final String message;
  const OrbitGoogleSignInException(this.message);

  @override
  String toString() => message;
}

String formatGoogleSignInError(Object error) {
  final raw = error.toString();
  if (error is PlatformException) {
    final combined = '${error.code} ${error.message ?? ''} ${error.details ?? ''}';
    if (combined.contains('10') || combined.contains('DEVELOPER_ERROR')) {
      return 'Google Sign-In config error (code 10): APK signing SHA-1 does not match Firebase OAuth client. Re-sign with orbit.keystore or register the build SHA-1 in Firebase.';
    }
    if (combined.contains('12500')) {
      return 'Google Sign-In blocked by Google OAuth Consent Screen (code 12500): publish OAuth app or add this Google account under Test Users.';
    }
    if (combined.contains('7') || combined.toLowerCase().contains('network')) {
      return 'Google Sign-In network error. Check your internet connection and try again.';
    }
    if (combined.contains('12501') || combined.toLowerCase().contains('cancel')) {
      return 'Google Sign-In was cancelled.';
    }
  }
  if (raw.contains('10')) {
    return 'Google Sign-In config error (code 10): APK SHA-1 mismatch with Firebase google-services.json.';
  }
  return 'Google Sign-In failed. Please use Email/OTP or try again.';
}

Future<OrbitGoogleAccountResult?> signInWithOrbitGoogle({
  String? fallbackNamePrefix,
}) async {
  // Attempt 1: Full OAuth (with serverClientId for idToken)
  // Attempt 2: Android-only OAuth (without serverClientId) if Web client triggers ApiException 10/12500
  final clients = <GoogleSignIn>[
    GoogleSignIn(
      serverClientId: kOrbitGoogleServerClientId,
      scopes: const ['email', 'profile'],
    ),
    GoogleSignIn(scopes: const ['email', 'profile']),
  ];

  Object? lastError;
  for (final client in clients) {
    try {
      try {
        if (await client.isSignedIn()) {
          await client.signOut();
        }
      } catch (_) {}

      final account = await client.signIn();
      if (account == null) {
        return null;
      }

      String? idToken;
      try {
        final auth = await account.authentication;
        idToken = auth.idToken;
      } catch (_) {}

      final email = account.email.trim();
      final rawName = (account.displayName ?? '').trim();
      final name = rawName.isNotEmpty
          ? rawName
          : (email.contains('@')
              ? email.split('@')[0]
              : (fallbackNamePrefix ?? 'User'));

      return OrbitGoogleAccountResult(
        email: email,
        displayName: name,
        photoUrl: account.photoUrl,
        idToken: idToken,
      );
    } catch (e) {
      lastError = e;
      debugPrint('GoogleSignIn attempt failed: $e');
      if (e is PlatformException &&
          (e.code == 'sign_in_canceled' ||
              (e.message ?? '').contains('12501'))) {
        return null;
      }
    }
  }

  if (lastError != null) {
    throw OrbitGoogleSignInException(formatGoogleSignInError(lastError));
  }
  return null;
}
