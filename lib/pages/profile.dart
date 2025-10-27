import 'package:animal_archive/services/auth_service.dart';
import 'package:animal_archive/widgets/app_bar.dart';
import 'package:flutter/material.dart';
import 'package:animal_archive/widgets/bottom_nav_bar.dart';

import 'package:animal_archive/pages/friends.dart';
import 'package:animal_archive/pages/catch_browse.dart';
import 'package:animal_archive/pages/view_friends_list.dart';
import 'package:animal_archive/pages/view_messages_list.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopNavBar(
        title: 'My Account',
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: CircleAvatar(
              backgroundColor: Colors.black,
              child: IconButton(
                icon: const Icon(Icons.logout, color: Colors.white),
                onPressed: () {
                  Navigator.pushNamed(context, '/signout');
                },
                tooltip: 'Sign Out',
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: GridView.count(
            shrinkWrap: true,
            // The button grid's columns
            crossAxisCount: 2,
            // The horizontal space between the button columns
            crossAxisSpacing: 30,
            // The vertical space between the button rows.
            mainAxisSpacing: 30,
            // Formats each button into a rectangle (1.0 is a square, while 1.2 makes it wider)
            childAspectRatio: 1.2,

            children: [
              _buildSquareButton(
                context, 
                label: 'Catches',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => CatchPage(userUID: AuthService().currentUser?.uid)),
                  );
                },
              ),

              _buildSquareButton(
                context, 
                label: 'Capture',
                onTap: () {
                  Navigator.pushNamed(context, '/camera');
                },
              ),

              _buildSquareButton(
                context,
                label: 'Friends',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FriendsPage()),
                  );
                },
              ),

              _buildSquareButton(
                context, 
                label: 'Messages',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ViewMessagesList()),
                  );
                },
              ),

            ],
          ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(),
    );
  }

  Widget _buildSquareButton(
    BuildContext context, {
    required String label,
    VoidCallback? onTap,
  }) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      onPressed: onTap,
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

