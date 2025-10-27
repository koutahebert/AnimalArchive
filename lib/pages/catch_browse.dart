import 'package:flutter/material.dart';
import 'package:animal_archive/widgets/bottom_nav_bar.dart';
import 'package:animal_archive/widgets/app_bar.dart';
import 'package:animal_archive/pages/catch_details.dart';
import 'package:animal_archive/services/firestore_animal_service.dart';
import 'package:animal_archive/models/animal_model.dart';

class CatchPage extends StatefulWidget {
  final String? pageTitle;
  final String? userUID;
  
  const CatchPage({super.key, this.pageTitle, this.userUID});

  @override
  State<CatchPage> createState() => _CatchPageState();
}

class _CatchPageState extends State<CatchPage> {
  final int _itemsPerPage = 12;
  int _currentPage = 0;
  final FirestoreAnimalService _firestoreService = FirestoreAnimalService();

  @override
  Widget build(BuildContext context) {
    // If user is not logged in, show a message
    if (widget.userUID == null) {
      return Scaffold(
        appBar: TopNavBar(title: widget.pageTitle ?? 'My Catches'),
        body: const Center(
          child: Text(
            'Please log in to view your catches',
            style: TextStyle(fontSize: 18),
          ),
        ),
        bottomNavigationBar: const BottomNavBar(),
      );
    }

    return Scaffold(
      appBar: TopNavBar(title: widget.pageTitle ?? 'My Catches'),
      body: StreamBuilder<List<UserCatch>>(
        stream: _firestoreService.getUserCatches(widget.userUID!),
        builder: (context, snapshot) {
          // Loading state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Error state
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading catches: ${snapshot.error}',
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          // Get the catches list
          final catches = snapshot.data ?? [];

          // Empty state
          if (catches.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.camera_alt, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No catches yet!',
                    style: TextStyle(fontSize: 24, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Use the camera to capture your first animal',
                    style: TextStyle(fontSize: 16, color: Colors.grey[500]),
                  ),
                ],
              ),
            );
          }

          // Calculate pagination
          final start = _currentPage * _itemsPerPage;
          final end = (_currentPage + 1) * _itemsPerPage;
          final pageItems = catches.sublist(
            start,
            end > catches.length ? catches.length : end,
          );

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Column(
              children: [
                // GRID START
                Expanded(
                  child: GridView.builder(
                    itemCount: pageItems.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1,
                    ),
                    itemBuilder: (context, index) {
                      final catch_ = pageItems[index];
                      
                      return GestureDetector(
                        onTap: () {
                          debugPrint("Catch clicked: ${catch_.animalName}");
                          // Navigate to details page with full catch data
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => CatchDetailsPage(
                                userCatch: catch_,
                              ),
                            ),
                          );
                        },
                        child: FutureBuilder<AnimalDescription?>(
                          future: _firestoreService.getAnimalDescById(catch_.animalDescId),
                          builder: (context, animalSnapshot) {
                            final rarity = animalSnapshot.data?.animalRarity ?? 1;
                            
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: rarity >= 9
                                ? Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      gradient: _getGradient(rarity),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(5),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(7),
                                        child: _buildImage(catch_),
                                      ),
                                    ),
                                  )
                                : Container(
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: _getBorderColor(rarity),
                                        width: 5,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(7),
                                      child: _buildImage(catch_),
                                    ),
                                  ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 12),

                // PAGINATION BUTTONS
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: _currentPage > 0
                          ? () => setState(() => _currentPage--)
                          : null,
                    ),
                    Text(
                      "Page ${_currentPage + 1} of ${(catches.length / _itemsPerPage).ceil()}",
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: end < catches.length
                          ? () => setState(() => _currentPage++)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: const BottomNavBar(),
    );
  }

  Widget _buildImage(UserCatch catch_) {
    return Image.network(
      catch_.imageUrl,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          color: Colors.grey[300],
          child: Center(
            child: CircularProgressIndicator(
              value: loadingProgress.expectedTotalBytes != null
                  ? loadingProgress.cumulativeBytesLoaded /
                      loadingProgress.expectedTotalBytes!
                  : null,
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        return Container(
          color: Colors.grey[300],
          child: const Icon(Icons.broken_image, size: 40),
        );
      },
    );
  }

  Color _getBorderColor(int rarity) {
    switch (rarity) {
      case 1:
        return const Color(0xFF9E9E9E); // Dull grey - Common
      case 2:
        return const Color(0xFFBDBDBD); // Light grey - Common+
      case 3:
        return const Color(0xFF66BB6A); // Bright green - Uncommon
      case 4:
        return const Color(0xFF4CAF50); // Vibrant green - Uncommon+
      case 5:
        return const Color(0xFF42A5F5); // Bright blue - Rare
      case 6:
        return const Color(0xFF2196F3); // Vibrant blue - Rare+
      case 7:
        return const Color(0xFF9C27B0); // Vibrant purple - Epic
      case 8: 
        return const Color(0xFFE91E63); // Bright magenta/pink - Legendary
      default:
        return Colors.black;
    }
  }

  LinearGradient _getGradient(int rarity) {
    switch (rarity) {
      case 9:
        // Mythic - Shimmering Gold (like holographic gold Pokémon card)
        return const LinearGradient(
          colors: [
            Color(0xFFFFD700), // Gold
            Color(0xFFFFE57F), // Light gold
            Color(0xFFFFC107), // Amber
            Color(0xFFFFD54F), // Golden yellow
            Color(0xFFFFB300), // Dark gold
            Color(0xFFFFD700), // Gold again
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.2, 0.4, 0.6, 0.8, 1.0],
        );
      case 10:
        // Ultra Rare - Rainbow holographic (like secret rare Pokémon)
        return const LinearGradient(
          colors: [
            Color(0xFFFF1744), // Bright red
            Color(0xFFFF9100), // Bright orange
            Color(0xFFFFEA00), // Bright yellow
            Color(0xFF00E676), // Bright green
            Color(0xFF00B0FF), // Bright cyan
            Color(0xFF651FFF), // Bright purple
            Color(0xFFFF1744), // Back to red for seamless loop
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.16, 0.33, 0.5, 0.66, 0.83, 1.0],
        );

      default:
        return const LinearGradient(
          colors: [Colors.black, Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }
}
