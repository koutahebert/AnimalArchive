import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _authenticationInstance = FirebaseAuth.instance;

  // Returns the current User from Firebase Auth
  User? get currentUser => _authenticationInstance.currentUser;

  // Returns a User object stream. This will notify the app whenever logs ins or log outs happen
  Stream<User?> get authStateChanges => _authenticationInstance.authStateChanges();

  Future<UserCredential?> signInWithGoogle() async {
    try {
      // Use a web-specific popup flow on the web platform so users can
      // pick an account (prompt=select_account). On mobile use the
      // google_sign_in native flow and exchange tokens for a Firebase credential.
      if (kIsWeb) {
        debugPrint('🌐 Using web sign-in flow');
        final provider = GoogleAuthProvider();
        // Force account chooser to appear
        provider.setCustomParameters({'prompt': 'select_account'});
        final userCredential = await _authenticationInstance.signInWithPopup(provider);
        debugPrint('✅ Web sign-in successful: ${userCredential.user?.email}');
        return userCredential;
      }

      // MOBILE PLATFORM: Use native OAuth flow
      debugPrint('📱 Using mobile sign-in flow');
      final GoogleSignIn googleSignIn = GoogleSignIn();
      await googleSignIn.signOut(); // marks as signed out => ensures popup appears
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      // The user canceled the sign-in flow
      if (googleUser == null) {
        debugPrint('⚠️ User canceled sign-in');
        return null;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final usersCredentials = await _authenticationInstance.signInWithCredential(credential);
      debugPrint('✅ Mobile sign-in successful: ${usersCredentials.user?.email}');
      return usersCredentials;

    } on FirebaseAuthException catch (error) {
      // Console error messages, in case you get stuck.
      // These are Firebase-specific errors (the most common ones)
      debugPrint('❌ Firebase Auth error: ${error.code} - ${error.message}');

      // Quick translation of common error codes:
      // 'popup-closed-by-user' = User closed the popup
      // 'cancelled-popup-request' = They tried to open multiple popups
      // 'popup-blocked' = Browser blocked our popup (enable popups)
      // 'account-exists-with-different-credential' = Email already used
      return null;
    } catch (error) {
      // Catch-all for any other errors
      debugPrint('❌ Something unexpected happened: $error');
      return null;
    }
  }

  Future<void> signOut() async {
    try {
      // If we used the native GoogleSignIn on mobile, sign out there too so
      // subsequent sign-ins show the account picker. On web, Firebase
      // signOut is sufficient.
      if (!kIsWeb) {
        try {
          await GoogleSignIn().signOut();
        } catch (_) {
          // ignore errors from google_sign_in signOut
        }
      }

      await _authenticationInstance.signOut();
      debugPrint('✅ Successfully signed out');
    } catch (error) {
      debugPrint('❌ Logout failed: $error');
    }
  }

  Map<String, dynamic>? getUserDataAsJson() {
    // Step 1.4
    final user = _authenticationInstance.currentUser;

    if (user == null) {
      return null;
    }

    return {
      'userId': user.uid, // Firebase's unique ID for this user
      'email': user.email, // Their email from Google
      'displayName': user.displayName, // Their name
      'photoURL': user.photoURL, // Profile picture URL
      'emailVerified': user.emailVerified, // Has Google verified their email?
      'isAnonymous':
          user.isAnonymous, // Are they anonymous? (nope, they used Google)
      'phoneNumber': user.phoneNumber, // Phone if they provided it
      'creationTime': user.metadata.creationTime
          ?.toIso8601String(), // When they first signed up
      'lastSignInTime': user.metadata.lastSignInTime
          ?.toIso8601String(), // Last time they logged in
      'tenantId': user.tenantId, // For multi-tenant apps (advanced stuff)
      'refreshToken':
          'HIDDEN_FOR_SECURITY', // Hide this token for security reasons
      'providerData': user.providerData
          .map((info) => {
                'providerId':
                    info.providerId, // "google.com"  shows they used Google
                'uid': info.uid, // Google's ID for them
                'displayName': info.displayName, // Name from Google
                'email': info.email, // Email from Google
                'photoURL': info.photoURL, // Photo from Google
                'phoneNumber': info.phoneNumber, // Phone from Google (if any)
              })
          .toList(),
      'authMethod': 'Firebase Built-in Google Auth',
      'workshopNote': 'See how clean this is? Firebase handles everything - '
          'no complex setup needed!',
    };
  }
}
