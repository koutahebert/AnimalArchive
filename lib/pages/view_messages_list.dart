import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:animal_archive/widgets/bottom_nav_bar.dart';
import 'package:animal_archive/widgets/app_bar.dart';
import 'package:animal_archive/pages/messages.dart';
import 'package:animal_archive/services/firestore_user_service.dart';

/// Shows the user's friend list.
/// Clicking on a friend element will open the Messaging feuture for that friend.
class ViewMessagesList extends StatefulWidget {
  const ViewMessagesList({super.key});

  @override
  State<ViewMessagesList> createState() => _ViewMessagesListState();
}

class _ViewMessagesListState extends State<ViewMessagesList> {
  final _userService = FirestoreUserService();
  final _searchController = TextEditingController();

  // Store maps with keys: 'uid', 'friendCode', 'displayName'
  // Dynamically stores a list of friends and filtered friends (from the search bar)
  List<Map<String, dynamic>> _friends = [];
  List<Map<String, dynamic>> _filtered = [];

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadFriends();
    _searchController.addListener(_filter);
  }

  Future<void> _loadFriends() async {
    // Gets the current user's ID from Firebase.
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _loading = true);
    try {
      // Returns a list of friendCodes (as strings)
      final friendCodes = await _userService.getFriendList(uid);

      final List<Map<String, dynamic>> results = [];

      // Loops through each friend code to check if there's a document for that friend code on the firestore database.
      for (final code in friendCodes) {
        final ref = await _userService.getUserByFriendCode(code);

        // If there isn't a firestore document corresponding to a given friend code, it skips this.
        if (ref == null) {
          continue;
        }

        final snap = await ref.get();
        final data = snap.data();

        // If the firestore document is empty it skips this.
        if (data == null) {
          continue;
        }

        // Adds certain friend information into the results list.
        results.add({
          'uid': ref.id,
          'friendCode': code,
          'displayName': data['displayName'] as String? ?? code,
        });
      }

      if (!mounted) {
        return;
      }

      // Updates the state.
      setState(() {
        _friends = results;
        _filtered = List.from(results);
      });
    } 
    
    catch (e) {
      debugPrint('loadFriends error: $e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // Filters friends according to user's typed inputs on the search bar.
  void _filter() {
    final q = _searchController.text.toLowerCase();
    setState(() {
      _filtered = _friends.where((f) {
        final name = (f['displayName'] as String?)?.toLowerCase() ?? '';
        final code = (f['friendCode'] as String?) ?? '';
        return name.contains(q) || code.contains(q);
      }).toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopNavBar(title: 'Messages'),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // To search for a specific friend using the page's search bar.
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Search friends',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Displays the list of friends with their displayNames and accompanying ids (friend codes).
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _filtered.isEmpty
                      ? const Center(child: Text('No friends found.'))
                      : ListView.separated(
                          itemCount: _filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final friend = _filtered[i];
                            final displayName = friend['displayName'] as String? ?? '';
                            final friendUid = friend['uid'] as String? ?? '';

                            return Card(
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: Colors.black,
                                  child: Icon(Icons.person, color: Colors.white),
                                ),
                                title: Text(displayName),
                                subtitle: Text(friend['friendCode'] ?? ''),
                                trailing: const Icon(Icons.message),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => MessagesPage(
                                        friendUid: friendUid,
                                        friendDisplayName: displayName,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(),
    );
  }
}

