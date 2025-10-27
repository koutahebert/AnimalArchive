import 'package:flutter/material.dart';

class BottomNavBar extends StatelessWidget {
  const BottomNavBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.center,
          
            children: [
              _buildNavItem(
                context,
                icon: Icons.home_rounded,
                onPressed: () {
                  Navigator.pushReplacementNamed(context, '/home');
                },
              ),
              _buildNavItem(
                context,
                icon: Icons.camera_alt_rounded,
                isCamera: true,
                onPressed: () {
                  Navigator.pushReplacementNamed(context, '/camera');
                },
              ),
              _buildNavItem(
                context,
                icon: Icons.person_rounded,
                onPressed: () {
                  Navigator.pushReplacementNamed(context, '/profile');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required IconData icon,
    required VoidCallback onPressed,
    bool isCamera = false,
  }) {
    return Container(
      decoration: isCamera
          ? BoxDecoration(
              color: Colors.black,
              shape: BoxShape.circle,
            )
          : null,
      child: IconButton(
        icon: Icon(
          icon,
          color: isCamera ? Colors.white : Colors.black87,
          size: isCamera ? 26 : 26,
        ),
        onPressed: onPressed,
      ),
    );
  }
}