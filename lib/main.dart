import 'package:animal_archive/home.dart';
import 'package:animal_archive/features/sightings/newSightingCamera.dart';
import 'package:animal_archive/pages/friend_request_success.dart';
import 'package:animal_archive/pages/incoming_friend_requests.dart';
import 'package:animal_archive/pages/profile.dart';
import 'package:animal_archive/pages/auth/signout_page.dart';
import 'package:animal_archive/pages/auth/signin_page.dart';
import 'package:animal_archive/pages/send_friend_request.dart';
import 'package:animal_archive/pages/view_friends_list.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:animal_archive/firebase_options.dart';
import 'package:flutter/rendering.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:animal_archive/services/firestore_user_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase with the current platform
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
  );

  debugPaintSizeEnabled = false;
  runApp(const AnimalArchiveApp());
}

class AnimalArchiveApp extends StatelessWidget {
  const AnimalArchiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const AuthWrapper(),
      routes: {
        '/signin': (context) => const SigninPage(),
        '/signout': (context) => const SignoutPage(),
        '/home': (context) => const HomePage(),
        '/camera': (context) => const NewSightingCameraPage(),
        '/profile': (context) => const ProfilePage(),
        '/friendList': (context) => const ViewFriendsList(),
        '/friendIncomingReq': (context) => const IncomingFriendRequests(),
        '/friendSendReq': (context) => const SendFriendRequest(),
        '/friendReqSuccess': (context) => const FriendRequestSuccess(),
      }
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final _userService = FirestoreUserService();

  @override
  Widget build(BuildContext context) {
    // StreamBuilder listens to auth state changes.
    // While waiting: show loading spinner.
    // If user is null: show SigninPage (always start here, even after signout).
    // If user is not null: show HomePage and create user doc asynchronously.
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {

        debugPrint('Auth state change: ${snapshot.connectionState}, hasData: ${snapshot.hasData}, error: ${snapshot.error}');

        // loading
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final User? user = snapshot.data;

        // is logged in
        if (user != null) {
          debugPrint('user signed in: (${user.uid})');
          // Create the user document if it's not already present. Run async
          // without awaiting so UI continues to build; any errors are logged.
          Future.microtask(() {
            return _userService.createUserIfNotExists(user).catchError((e) {
              debugPrint('Failed to create user doc: $e');
            });
          });
          // Always navigate to home when logged in.
          return const HomePage();
        }

        // not logged in
        debugPrint("user not logged in");
        return const SigninPage();
      },
    );
  }
}
