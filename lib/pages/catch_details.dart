import 'package:flutter/material.dart';
import 'package:animal_archive/widgets/bottom_nav_bar.dart';
import 'package:animal_archive/models/animal_model.dart';
import 'package:animal_archive/services/firestore_animal_service.dart';

class CatchDetailsPage extends StatefulWidget {
  final UserCatch userCatch;
  
  const CatchDetailsPage({super.key, required this.userCatch});

  @override
  State<CatchDetailsPage> createState() => _CatchDetailsPageState();
}

class _CatchDetailsPageState extends State<CatchDetailsPage> {
  final FirestoreAnimalService _firestoreService = FirestoreAnimalService();
  AnimalDescription? _animalDescription;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnimalDescription();
  }

  Future<void> _loadAnimalDescription() async {
    try {
      final description = await _firestoreService.getAnimalDescById(widget.userCatch.animalDescId);
      setState(() {
        _animalDescription = description;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading animal description: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get the rarity to determine background color
    final rarity = _animalDescription?.animalRarity ?? 1;
    
    // Scaffold provides the basic visual structure for the page
    // It includes areas for app bar, body, bottom navigation, etc.
    return Scaffold(
      // backgroundColor sets the background color for the entire page
      // Dynamic color based on rarity (Pokémon card style)
      backgroundColor: _getBackgroundColor(rarity),

      // AppBar is the top bar of the page
      appBar: AppBar(
        // backgroundColor sets the app bar color to white
        backgroundColor: Colors.white,

        // elevation is the shadow depth - 0 means no shadow for a flat, modern look
        elevation: 0,

        // leading is the widget that appears at the start (left side) of the app bar
        // IconButton creates a clickable icon button
        leading: IconButton(
          // icon property defines what icon to show
          // Icons.arrow_back is the standard back arrow icon
          icon: const Icon(Icons.arrow_back),

          // color makes the back arrow black for monochrome design
          color: Colors.black,

          // onPressed is the function that runs when the button is tapped
          // Navigator.pop removes the current page from the navigation stack,
          // returning to the previous page
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),

      // body contains the main content of the page
      // SingleChildScrollView makes the content scrollable if it's too tall for the screen
      body: SingleChildScrollView(
        // child defines what's inside the scrollable area
        child: Column(
          // Column arranges its children vertically (top to bottom)
          // crossAxisAlignment determines horizontal alignment
          // CrossAxisAlignment.stretch makes children fill the full width
          crossAxisAlignment: CrossAxisAlignment.stretch,

          // children is a list of widgets that will be stacked vertically
          children: [
            // Container for the image section
            Container(
              // height sets a fixed height for the image container
              height: 350,

              // margin adds space around the container
              // EdgeInsets.all(16) adds 16 pixels of space on all sides
              margin: const EdgeInsets.all(16),

              // decoration adds visual styling to the container
              decoration: BoxDecoration(
                // color sets the background color to white
                color: Colors.white,

                // borderRadius makes the corners rounded
                // BorderRadius.circular(16) creates rounded corners with 16 pixel radius
                borderRadius: BorderRadius.circular(16),

                // boxShadow adds a shadow effect
                boxShadow: [
                  BoxShadow(
                    // color sets the shadow color - black with 5% opacity
                    color: Colors.black.withValues(alpha: 0.05),

                    // blurRadius controls how blurry/soft the shadow is
                    blurRadius: 10,

                    // offset moves the shadow position (x, y)
                    // (0, 4) moves shadow 4 pixels down
                    offset: const Offset(0, 4),
                  ),
                ],
              ),

              // child is what goes inside the container
              // ClipRRect clips its child with rounded corners
              child: ClipRRect(
                // borderRadius must match the container for consistent rounding
                borderRadius: BorderRadius.circular(16),

                // Display the actual catch image from Firebase Storage
                child: Image.network(
                  widget.userCatch.imageUrl,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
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
                      child: const Center(
                        child: Icon(
                          Icons.broken_image,
                          size: 80,
                          color: Colors.grey,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // SizedBox creates empty space (vertical gap of 8 pixels)
            const SizedBox(height: 8),

            // Container for the animal name
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              child: _isLoading
                  ? const CircularProgressIndicator()
                  : Text(
                      _animalDescription?.animalName ?? widget.userCatch.animalName,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[900],
                      ),
                    ),
            ),

            // Another vertical gap
            const SizedBox(height: 24),

            // Container for the statistics section
            Container(
              // margin adds space on left, right, and bottom
              margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),

              // padding adds space inside the container (around the content)
              padding: const EdgeInsets.all(20),

              // decoration styles the container
              decoration: BoxDecoration(
                // white background
                color: Colors.white,

                // rounded corners
                borderRadius: BorderRadius.circular(16),

                // subtle shadow
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),

              // Column for statistics items
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Statistics:',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[900],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildStatRow('Rarity:', '${_animalDescription?.animalRarity ?? 0}/10'),
                        const SizedBox(height: 12),
                        _buildStatRow('Size:', '${_animalDescription?.sizeMeters ?? 0}m'),
                        const SizedBox(height: 12),
                        _buildStatRow('Type:', _animalDescription?.type ?? 'Unknown'),
                        const SizedBox(height: 12),
                        _buildStatRow('Location:', _animalDescription?.locationContinents.join(', ') ?? 'Unknown'),
                      ],
                    ),
            ),

            // Container for the description section
            Container(
              margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Description:',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[900],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _animalDescription?.animalDescription ?? 'No description available.',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[700],
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
            ),

            // Extra space at the bottom so content doesn't hide behind nav bar
            const SizedBox(height: 80),
          ],
        ),
      ),

      // bottomNavigationBar adds the navigation bar at the bottom
      bottomNavigationBar: const BottomNavBar(),
    );
  }

  /// Helper method to build a statistic row
  /// This is a private method (starts with _) that creates consistent stat rows
  /// Takes a label (like "Rarity:") and a value (like "10/10")
  /// Returns a Row widget
  Widget _buildStatRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Label text
        Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        
        const SizedBox(width: 8),

        // Value text wrapped in Flexible to prevent overflow and allow wrapping
        Flexible(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.right,
            softWrap: true,
          ),
        ),
      ],
    );
  }

  /// Returns background color based on rarity (lighter tints for readability)
  Color _getBackgroundColor(int rarity) {
    switch (rarity) {
      case 1:
        return const Color(0xFFF5F5F5); // Very light grey - Common
      case 2:
        return const Color(0xFFF8F8F8); // Almost white grey - Common+
      case 3:
        return const Color(0xFFE8F5E9); // Light green tint - Uncommon
      case 4:
        return const Color(0xFFE0F2F1); // Light teal tint - Uncommon+
      case 5:
        return const Color(0xFFE3F2FD); // Light blue tint - Rare
      case 6:
        return const Color(0xFFE1F5FE); // Light cyan tint - Rare+
      case 7:
        return const Color(0xFFF3E5F5); // Light purple tint - Epic
      case 8:
        return const Color(0xFFFCE4EC); // Light pink tint - Legendary
      case 9:
        return const Color(0xFFFFF9E1); // Light gold tint - Mythic
      case 10:
        return const Color(0xFFFFF3E0); // Light rainbow/orange tint - Ultra Rare
      default:
        return Colors.grey[100]!;
    }
  }
}
