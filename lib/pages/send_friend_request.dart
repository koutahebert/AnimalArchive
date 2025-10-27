import 'package:flutter/material.dart';
import 'package:animal_archive/widgets/bottom_nav_bar.dart';
import 'package:animal_archive/widgets/app_bar.dart';
import 'package:animal_archive/services/firestore_user_service.dart';
import 'package:animal_archive/services/auth_service.dart';

// Created a Stateful Widget for Friend Request since users will type dynamic information into a textbox to add new friends.
class SendFriendRequest extends StatefulWidget {
  const SendFriendRequest({super.key});

  @override
  State<SendFriendRequest> createState() => _SendFriendRequestState();
}

class _SendFriendRequestState extends State<SendFriendRequest> {
  // To type in the search bar.
  final TextEditingController _controller = TextEditingController();
  final userUID = AuthService().currentUser?.uid;
  final _firestoreUserService = FirestoreUserService();
  bool _isLoading = false;

  @override
  void dispose() {
    // Gets rid of the controller from this state.
    _controller.dispose(); 
    super.dispose();
  }

  Future<bool> _sendFriendRequest() async {
    if (userUID == null) {
      debugPrint('❌ User UID is null');
      return false;
    }

    final friendCode = _controller.text.trim();
    if (friendCode.length != 8 || !RegExp(r'^[0-9]+$').hasMatch(friendCode)) {
      debugPrint('invalid friendCode'); // friendcodes are 8 digits
      return false;
    }

    try {
      return await _firestoreUserService.sendFriendRequestByFriendCode(userUID!, friendCode);
    } catch (e, st) {
      debugPrint('Error sending friend request: $e\n$st');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopNavBar(title: 'Add Friend'),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min, // Vertically Centers the page content 
            children: [
              Text(
                'Add a new friend',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.black54,
                ),
              ),

              // Vertical Spacing 
              const SizedBox(height: 25), 


              // Textbox for players to type their friend's usernames for Friend Requests
              TextField(
                controller: _controller,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.black38),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.black, width: 2),
                  ),
                  labelText: 'Enter friend code',
                ),
              ),

              // Vertical spacing 
              const SizedBox(height: 25), 

              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black, 
                  foregroundColor: Colors.white, 
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isLoading
                    ? null
                    : () async {
                        // hide keyboard
                        FocusScope.of(context).unfocus();

                        // Capture context-bound objects before the async gap to avoid
                        // using State.context after an await (and satisfy the linter).
                        final scaffoldMessenger = ScaffoldMessenger.of(context);
                        final navigator = Navigator.of(context);

                        // mark loading state before the async call
                        setState(() => _isLoading = true);

                        final success = await _sendFriendRequest();

                        // Guard against using the State after the async gap
                        if (!mounted) return;

                        // update state and navigate/show messages only if still mounted
                        setState(() => _isLoading = false);

                        if (success) {
                          navigator.pushNamed('/friendReqSuccess');
                        } else {
                          scaffoldMessenger.showSnackBar(
                            const SnackBar(
                              content: Text('Invalid friend code.'),
                              backgroundColor: Colors.red,
                              duration: Duration(seconds: 3),
                            ),
                          );
                        }
                      },
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Send Friend Request'),
              ),

              const SizedBox(height: 60), // spacing between buttons

              Builder(builder: (context) {
                final uid = AuthService().currentUser?.uid;
                if (uid == null) {
                  return const Text(
                    'Your friend code: (not signed in)',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, color: Colors.black54),
                  );
                }

                return FutureBuilder<String>(
                  future: _firestoreUserService.getFriendCode(uid),
                  builder: (ctx, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      );
                    }
                    final code = snapshot.data ?? '';
                    return Text(
                      'Your friend code: $code',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18, color: Colors.black54),
                    );
                  },
                );
              }),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(),
    );
  }
}