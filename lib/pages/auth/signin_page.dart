import 'package:animal_archive/services/auth_service.dart';
import 'package:flutter/material.dart';

class SigninPage extends StatefulWidget {
  const SigninPage({super.key});

  @override
  State<SigninPage> createState() => _SigninPageState();
}

class _SigninPageState extends State<SigninPage> {
  final AuthService _authService = AuthService();
  bool _isSigningIn = false;

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isSigningIn = true;
    });

    try {
      final userCredentials = await _authService.signInWithGoogle();

      if (userCredentials != null && mounted) {
        final displayName = userCredentials.user?.displayName ?? 'User';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            // Displays the Success message with the user's name
            content: Text('Hi, $displayName!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
        Navigator.pushReplacementNamed(context, '/home');
      }

    } catch (error) {
      // Handle sign-in errors with user-friendly messages
      debugPrint('❌ Sign-in failed: $error');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sign-in failed. Please try again.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSigningIn = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign in'),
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
                    // Google Sign-In Button
                    child: ElevatedButton.icon(
                      onPressed: _isSigningIn ? null : _handleGoogleSignIn,
                      icon: _isSigningIn
                          ? const SizedBox(
                              width: 70,
                              height: 30,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Image.asset(
                              'assets/images/google_logo.png',
                              height: 24,
                              width: 24,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(Icons.login, size: 24),
                            ),
                      label: Text(
                        _isSigningIn ? 'Signing in...' : 'Sign in with Google',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black87,
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

