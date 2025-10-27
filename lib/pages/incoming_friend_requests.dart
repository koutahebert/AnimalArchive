import 'package:animal_archive/services/auth_service.dart';
import 'package:animal_archive/services/firestore_user_service.dart';
import 'package:animal_archive/widgets/app_bar.dart';
import 'package:animal_archive/widgets/bottom_nav_bar.dart';
import 'package:flutter/material.dart';

class IncomingFriendRequests extends StatefulWidget {
  const IncomingFriendRequests({super.key});

  @override
  State<IncomingFriendRequests> createState() => _IncomingFriendRequestsState();
}

class _IncomingFriendRequestsState extends State<IncomingFriendRequests> {
  final _firestoreUserService = FirestoreUserService();

  final userUID = AuthService().currentUser?.uid;

  // list of friendCodes
  List<String> _incomingRequestsList = [];
  // Map friendCode -> displayName (if available)
  final Map<String, String> _displayNames = {};
  // Track which friendCodes are currently being processed to disable buttons
  final Set<String> _processing = <String>{};

  @override
  void initState() {
    super.initState();
    _loadIncomingRequestsList();
  }

  Future<void> _loadIncomingRequestsList() async {
    if (userUID == null) {
      debugPrint('❌ User UID is null');
      return;
    }

    try {
      final incomingList = await _firestoreUserService.getIncomingFriendRequests(userUID!);

      // Prefetch display names in parallel; failures fall back to empty string
      final Map<String, String> names = {};
      await Future.wait(incomingList.map((code) async {
        try {
          final name = await _firestoreUserService.getDisplayNameByFriendCode(code);
          if (name.isNotEmpty) names[code] = name;
        } catch (e) {
          debugPrint('❌ Failed to load display name for $code: $e');
        }
      }));

      if (!mounted) return;
      setState(() {
        _incomingRequestsList = incomingList;
        _displayNames.clear();
        _displayNames.addAll(names);
      });
    } catch (e) {
      debugPrint('❌ Error loading incoming list: $e');
    }
  }

  Future<void> _acceptRequest(String friendCode) async {
    if (userUID == null) return;

    // Capture scaffold messenger before async gap
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _processing.add(friendCode));
    try {
    final success = await _firestoreUserService.confirmFriendRequestByFriendCode(userUID!, friendCode);

      if (!mounted) return;

      setState(() {
        _processing.remove(friendCode);
        if (success) {
          _incomingRequestsList.remove(friendCode);
          _displayNames.remove(friendCode);
        }
      });

      messenger.showSnackBar(SnackBar(
        content: Text(success ? 'Friend request accepted.' : 'Friend no longer exists.'),
        backgroundColor: success ? Colors.green : Colors.orange,
        duration: const Duration(seconds: 2),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _processing.remove(friendCode));
      messenger.showSnackBar(const SnackBar(
        content: Text('Error accepting friend request.'),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
      ));
    }
  }

  Future<void> _rejectRequest(String friendCode) async {
    if (userUID == null) return;

    final messenger = ScaffoldMessenger.of(context);

    setState(() => _processing.add(friendCode));
    try {
      await _firestoreUserService.rejectFriendRequestByFriendCode(userUID!, friendCode);

      if (!mounted) return;

      setState(() {
        _processing.remove(friendCode);
        _incomingRequestsList.remove(friendCode);
        _displayNames.remove(friendCode);
      });

      messenger.showSnackBar(const SnackBar(
        content: Text('Friend request rejected.'),
        duration: Duration(seconds: 2),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _processing.remove(friendCode));
      messenger.showSnackBar(const SnackBar(
        content: Text('Error rejecting friend request.'),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopNavBar(
        title: 'Friend Requests',
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // For each Friend Item in the Friends List.
            Expanded(
              child: _incomingRequestsList.isNotEmpty
                  ? ListView.builder(
                      itemCount: _incomingRequestsList.length,
                      itemBuilder: (context, index) {
                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            title: Text(
                              _displayNames[_incomingRequestsList[index]] ?? _incomingRequestsList[index],
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            subtitle: Text(
                              _incomingRequestsList[index],
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.grey,
                              ),
                            ),
                            leading: const CircleAvatar(
                              backgroundColor: Colors.black,
                              child: Icon(Icons.person, color: Colors.white),
                            ),
                            trailing: SizedBox(
                                  width: 120,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    mainAxisSize: MainAxisSize.max,
                                    children: [
                                      // Accept button
                                      IconButton(
                                        tooltip: 'Accept',
                                        icon: _processing.contains(_incomingRequestsList[index])
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(strokeWidth: 2),
                                              )
                                            : const Icon(Icons.check, color: Colors.green),
                                        onPressed: _processing.contains(_incomingRequestsList[index])
                                            ? null
                                            : () => _acceptRequest(_incomingRequestsList[index]),
                                      ),
                                      // Reject button
                                      IconButton(
                                        tooltip: 'Reject',
                                        icon: const Icon(Icons.clear, color: Colors.red),
                                        onPressed: _processing.contains(_incomingRequestsList[index])
                                            ? null
                                            : () => _rejectRequest(_incomingRequestsList[index]),
                                      ),
                                    ],
                                  ),
                                ),
                          ),
                        );
                      },
                    )
                  : const Center(
                      child: Text(
                        'No friends matching this Username.',
                        style: TextStyle(color: Colors.black),
                      ),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(),
    );
  }

}