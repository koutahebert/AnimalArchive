
import 'package:animal_archive/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:animal_archive/widgets/bottom_nav_bar.dart';
import 'package:camera/camera.dart';
import 'camera_view.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:animal_archive/services/openai_service.dart';
import 'package:animal_archive/services/storage_service.dart';
import 'package:animal_archive/services/firestore_animal_service.dart';
import 'package:animal_archive/models/animal_model.dart';
import 'package:animal_archive/pages/catch_browse.dart';


class NewSightingCameraPage extends StatefulWidget {
  const NewSightingCameraPage({super.key});

  @override
  State<NewSightingCameraPage> createState() => _NewSightingCameraPageState();
}

class _NewSightingCameraPageState extends State<NewSightingCameraPage> {
  XFile? _capturedXFile; // holds the captured image from CameraView (temp path)
  File? _savedFile;      // persistent copy in app documents (previewed & kept)
  bool _isSaving = false;
  bool _isIdentifying = false;
  String _statusMessage = '';

  // Services
  final OpenAIService _openAIService = OpenAIService();
  final StorageService _storageService = StorageService();
  final FirestoreAnimalService _firestoreService = FirestoreAnimalService();

  // called by CameraView when a picture is taken
  Future<void> _onCapture(XFile xfile) async {
    setState(() {
      _capturedXFile = xfile;
      _isSaving = true;
    });

    // copy to app documents to persist (optional but recommended)
    final appDir = await getApplicationDocumentsDirectory();
    final filename = '${DateTime.now().millisecondsSinceEpoch}_${p.basename(xfile.path)}';
    final saveDir = Directory(p.join(appDir.path, 'sightings'));
    if (!await saveDir.exists()) await saveDir.create(recursive: true);
    final dest = File(p.join(saveDir.path, filename));
    final copied = await File(xfile.path).copy(dest.path);

    setState(() {
      _savedFile = copied;
      _isSaving = false;
    });
  }

  // user wants to retake: clear saved file and show camera again
  void _retake() {
    // optionally delete _savedFile here if you copied it
    setState(() {
      _capturedXFile = null;
      _savedFile = null;
    });
  }

  // user accepts the photo: do backend upload or persist metadata
  Future<void> _keep() async {
    if (_savedFile == null) return;

    // Get current user
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: You must be logged in to save catches')),
      );
      return;
    }

    setState(() {
      _isIdentifying = true;
      _statusMessage = 'Identifying animal...';
    });

    try {
      // Step 1: Identify animal using OpenAI
      debugPrint('🔍 Step 1: Identifying animal with OpenAI...');
      final animalDescription = await _openAIService.identifyAnimal(_savedFile!);
      
      setState(() {
        _statusMessage = 'Found ${animalDescription.animalName}! Saving...';
      });

      // Step 2: Get or create animal description in Firestore
      debugPrint('📝 Step 2: Getting/creating animal description in Firestore...');
      final animalDescId = await _firestoreService.getOrCreateAnimalDesc(animalDescription);

      // Step 3: Upload image to Firebase Storage
      debugPrint('📤 Step 3: Uploading image to Firebase Storage...');
      final imageUrl = await _storageService.uploadCatchImage(_savedFile!, currentUser.uid);

      // Step 4: Create user catch and add to Firestore
      debugPrint('💾 Step 4: Adding catch to user profile...');
      final userCatch = UserCatch(
        animalName: animalDescription.animalName,
        animalDescId: animalDescId,
        imageUrl: imageUrl,
        caughtAt: DateTime.now(),
      );

      await _firestoreService.addUserCatch(currentUser.uid, userCatch);

      setState(() {
        _isIdentifying = false;
        _statusMessage = '';
      });

      // Success! Show message and navigate to catches page
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${animalDescription.animalName} added to your collection!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        // Navigate to catches page
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => CatchPage(pageTitle: 'My Catches', userUID: AuthService().currentUser?.uid),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isIdentifying = false;
        _statusMessage = '';
      });

      debugPrint('❌ Error in _keep(): $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: const TopNavBar(title: 'New Sighting'),
      extendBody: true,
      body: _savedFile == null
          // show the camera when we don't have a saved capture
          ? CameraView(
              onCapture: (xfile) => _onCapture(xfile),
            )
          // how do i print a message saying does this image correctly capture the animal sighting?
          
          // show preview + actions when we have a saved file
          : Stack(
            children: [
              Positioned.fill(
                child: FittedBox(
                    fit: BoxFit.cover,
                  child: Image.file(
                    _savedFile!,
                  ),
                ),
              ),
              if (_isSaving || _isIdentifying)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withOpacity(0.6),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                          if (_statusMessage.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text(
                              _statusMessage,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                
              if (!_isIdentifying)
                Positioned(
                  bottom: 200,
                  left: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Does this image correctly capture the animal sighting?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              if (!_isIdentifying)
                Positioned(
                  bottom: 120,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,

                    children: [
                      IconButton(
                        onPressed: _retake,
                        icon: const Icon(Icons.refresh, color: Colors.red, size: 40),
                        // put a shawdow behind the icon for better visibility
                        
                      ),
                      IconButton(
                        onPressed: _keep,
                        icon: const Icon(Icons.check_circle, color: Colors.green, size: 40),

                      ),
                    ],
                  ),
                ),
            ],
            
          ),
          bottomNavigationBar: const BottomNavBar(),
    );
  }
}
