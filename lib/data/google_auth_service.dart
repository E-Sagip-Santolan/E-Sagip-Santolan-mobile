import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'api_config.dart';
import 'api_exception.dart';

bool _isFlutterTestEnv() {
  if (kIsWeb) return false;
  try {
    return Platform.environment.containsKey('FLUTTER_TEST');
  } catch (_) {
    return false;
  }
}

class GoogleAccountCredential {
  final String idToken;
  final String? email;
  final String? displayName;

  const GoogleAccountCredential({
    required this.idToken,
    this.email,
    this.displayName,
  });
}

abstract class GoogleAuthService {
  /// Launches the Google account picker and returns a verified ID token,
  /// or `null` if the volunteer cancels the sign-in flow.
  Future<GoogleAccountCredential?> signIn();

  /// Signs out any cached native Google session.
  Future<void> signOut();
}

class DeviceGoogleAuthService implements GoogleAuthService {
  final GoogleSignIn _googleSignIn;

  DeviceGoogleAuthService({GoogleSignIn? googleSignIn})
      : _googleSignIn = googleSignIn ??
            GoogleSignIn(
              scopes: const ['email', 'profile'],
              serverClientId: googleServerClientId.trim().isEmpty
                  ? null
                  : googleServerClientId.trim(),
            );

  @override
  Future<GoogleAccountCredential?> signIn() async {
    try {
      // Clear any previous native Google selection so the volunteer can choose
      // the intended Gmail account cleanly.
      try {
        await _googleSignIn.signOut();
      } catch (_) {
        // Ignore silent sign-out errors if no prior session existed.
      }

      final account = await _googleSignIn.signIn();
      if (account == null) {
        return null;
      }

      final auth = await account.authentication;
      final idToken = auth.idToken?.trim();
      if (idToken == null || idToken.isEmpty) {
        throw ApiException(
          message:
              'Google Sign-In did not return a verification token. Please make sure Google Sign-In is configured on this build and try again.',
        );
      }

      return GoogleAccountCredential(
        idToken: idToken,
        email: account.email,
        displayName: account.displayName,
      );
    } on ApiException {
      rethrow;
    } on PlatformException catch (e) {
      if (e.code == 'sign_in_canceled') {
        return null;
      }
      final raw = '${e.code} ${e.message ?? ''}'.trim();
      if (raw.contains('ApiException: 10') || raw.contains('sign_in_failed')) {
        if (raw.contains('ApiException: 10')) {
          throw ApiException(
            message:
                'Google Sign-In is not configured for this app build yet (SHA-1 / OAuth Client ID mismatch). Please sign in with email and password or rebuild with GOOGLE_SERVER_CLIENT_ID.',
          );
        }
        if (raw.contains('ApiException: 7')) {
          throw ApiException(
            message:
                'Network error while connecting to Google Sign-In. Please check your internet connection and try again.',
          );
        }
      }
      throw ApiException(
        message: e.message?.trim().isNotEmpty == true
            ? e.message!.trim()
            : 'Unable to sign in with Google right now. Please try again.',
      );
    } catch (_) {
      throw ApiException(
        message: 'Unable to sign in with Google right now. Please try again.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    if (_isFlutterTestEnv()) return;
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Best-effort native Google sign-out.
    }
  }
}

class MockGoogleAuthService implements GoogleAuthService {
  final String idToken;
  final String email;
  final String displayName;

  const MockGoogleAuthService({
    this.idToken = 'mock-google-id-token',
    this.email = 'juan.volunteer@gmail.com',
    this.displayName = 'Juan Dela Cruz',
  });

  @override
  Future<GoogleAccountCredential?> signIn() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return GoogleAccountCredential(
      idToken: idToken,
      email: email,
      displayName: displayName,
    );
  }

  @override
  Future<void> signOut() async {}
}
