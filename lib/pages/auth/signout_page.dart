import 'package:animal_archive/services/auth_service.dart';
import 'package:flutter/material.dart';

class SignoutPage extends StatefulWidget {
  const SignoutPage({super.key});

  @override
  State<SignoutPage> createState() => _SignoutPageState();
}

class _SignoutPageState extends State<SignoutPage> {
  final AuthService _authService = AuthService();
  bool _isSigningOut = false;

  Future<void> _handleGoogleSignOut() async {
    setState(() {
      _isSigningOut = true;
    });

    try {
      await _authService.signOut();

      // vvv Show the following block below if login success
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Goodbye, User!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        debugPrint('signed out!');
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }

    } catch (error) {
      // Handle sign-in errors with user-friendly messages
      debugPrint('❌ Sign-out failed: $error');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sign-out failed. Please try again.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSigningOut = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Sign out"),
      ),
      body: Center(
        child: Column(
          children: [
            const SizedBox(height: 32),

            // Black Background Box surrounding our app logo and button
            Container(
              width: 300,           
              height: 310,
              padding: const EdgeInsets.all(24), 
              decoration: BoxDecoration(
                // For the background color of the box
                color: Colors.black, 
                borderRadius: BorderRadius.circular(12),
              ),

              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Modern logo/icon with shadow
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.pets_rounded,
                      size: 60,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 40),

                  SizedBox(
                    height: 70,
                    width: 200,
                    // Sign out Button
                    child: ElevatedButton.icon(
                      onPressed: _isSigningOut ? null : _handleGoogleSignOut,
                      icon: _isSigningOut
                          ? const SizedBox(
                              width: 30,
                              height: 30,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Image.asset(
                              'assets/icons/google_logo.png',
                              height: 24,
                              width: 24,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(Icons.login, size: 24, color: Colors.black),
                            ),

                      label: Text(
                        _isSigningOut ? 'Signing out...' : 'Sign out',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                        ),
                      ),

                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

