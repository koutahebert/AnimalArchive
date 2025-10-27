import 'package:animal_archive/services/auth_service.dart';
import 'package:animal_archive/services/firestore_user_service.dart';
import 'package:flutter/material.dart';
import 'package:animal_archive/widgets/bottom_nav_bar.dart';
import 'package:animal_archive/widgets/app_bar.dart';
import 'package:animal_archive/pages/catch_browse.dart';

// Using a Stateful Widget since the Friends List is a dynamic component. 
class ViewFriendsList extends StatefulWidget {
  const ViewFriendsList({super.key});

  @override
  State<ViewFriendsList> createState() => _ViewFriendsListState();
}

class _ViewFriendsListState extends State<ViewFriendsList> {
  // To type in the search bar
  final TextEditingController _searchFriendsController = TextEditingController();

  final userUID = AuthService().currentUser?.uid;
  final _firestoreUserService = FirestoreUserService();

  // user's friends list as stored in firestore
  List<String> _friendsList = [];

  // Map friendCode -> displayName (if available)
  final Map<String, String> _displayNames = {};

  // Will be used to store a list of friends matching the user's search query from the search bar
  List<String> _filteredFriends = [];

  @override
  void initState() {
    super.initState();
    _loadFriendsList();

    _searchFriendsController.addListener(() {
      filterFriends();
    });
  }

  /// Load the friends list from Firestore for the current user.
  Future<void> _loadFriendsList() async {
    if (userUID == null) {
      debugPrint('❌ User UID is null');
      return;
    }

    try {
      final friendsList = await _firestoreUserService.getFriendList(userUID!);

      final Map<String, String> names = {};
      await Future.wait(friendsList.map((code) async {
        try {
          final name = await _firestoreUserService.getDisplayNameByFriendCode(code);
          if (name.isNotEmpty) names[code] = name;
        } catch (e) {
          debugPrint('❌ Failed to load display name for $code: $e');
        }
      }));

      if (!mounted) return;

      setState(() {
        _friendsList = friendsList;
        _filteredFriends = List.from(_friendsList);
        _displayNames.clear();
        _displayNames.addAll(names);
      });
    } catch (e) {
      debugPrint('❌ Error loading friends list: $e');
    }
  }

  void filterFriends() {
    // Gets the user's friend search query from the search bar.
    final friendsQuery = _searchFriendsController.text.toLowerCase();
    // Updates the widget's state for UI changes.
    setState(() {
      _filteredFriends = _friendsList
          // Filters by keeping friends whose display name OR friend code matches the query
          .where((friendCode) {
            final displayName = _displayNames[friendCode] ?? '';
            return displayName.toLowerCase().contains(friendsQuery) ||
                friendCode.contains(friendsQuery);
          })
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopNavBar(
        title: 'Friends List',
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: CircleAvatar(
              backgroundColor: Colors.black,
              child: IconButton(
                icon: const Icon(Icons.add_reaction_sharp, color: Colors.white),
                onPressed: () {
                  Navigator.pushNamed(context, '/friendIncomingReq');
                },
                tooltip: 'Friend Requests',
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Search bar to find a specific friend (using their username)
            TextField(
              controller: _searchFriendsController,
              decoration: InputDecoration(
                labelText: 'Search for friends by username',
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
                prefixIcon: const Icon(Icons.search),
              ),
            ),

            const SizedBox(height: 22),

            // For each Friend Item in the Friends List.
            Expanded(
              child: _filteredFriends.isNotEmpty
                  ? ListView.builder(
                      itemCount: _filteredFriends.length,
                      itemBuilder: (context, index) {
                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            title: Text(
                              _displayNames[_filteredFriends[index]] ?? _filteredFriends[index],
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            subtitle: const Text('Tap to view catches'),
                            leading: const CircleAvatar(
                              backgroundColor: Colors.black,
                              child: Icon(Icons.person, color: Colors.white),
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                            onTap: () async {
                              // Navigate to friend's catches page

                              final navigator = Navigator.of(context);

                              final friendUser = await FirestoreUserService().getUserByFriendCode(_filteredFriends[index]);

                              // Guard against using the State after the async gap
                              if (!mounted) return;

                              navigator.push(
                                MaterialPageRoute(
                                  builder: (_) => CatchPage(
                                    pageTitle: "${_displayNames[_filteredFriends[index]] ?? _filteredFriends[index]}'s Catches",
                                    userUID: friendUser!.id,
                                  ),
                                ),
                              );
                            },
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

  @override
  // Gets rid of the controller from this state.
  void dispose() {
    _searchFriendsController.dispose();
    super.dispose();
  }
}