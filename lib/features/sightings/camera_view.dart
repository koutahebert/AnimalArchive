// Every import brings in a library we need for this widget.
import 'package:flutter/material.dart'; // Core Flutter UI types like Widget, BuildContext, and Material components.
import 'package:camera/camera.dart'; // Camera plugin: lets us list cameras, control one camera, and show a preview.
import 'package:permission_handler/permission_handler.dart'; // Cross platform runtime permissions for camera access.

// A reusable widget that shows a large live camera preview with overlay controls.
// You can use it on any page and listen for captures with the onCapture callback.
class CameraView extends StatefulWidget {
  // Callback that gives you the taken picture file, so you can save or analyze it.
  final ValueChanged<XFile>? onCapture;

  // Constructor with an optional onCapture callback and a key for the widget tree.
  const CameraView({super.key, this.onCapture});

  // Because we manage a controller and permission state, we need StatefulWidget.
  @override
  State<CameraView> createState() => _CameraViewState();
}

// The private State class holds controllers, async initialization, and UI.
class _CameraViewState extends State<CameraView> with WidgetsBindingObserver {
  // List of all available cameras on the device (front, back).
  List<CameraDescription>? _cameras;

  // The active camera controller we use to show preview and take photos.
  CameraController? _controller;

  // A future that completes when the camera has finished initializing.
  Future<void>? _initFuture;

  // Whether the user granted camera permission.
  bool _hasPermission = false;

  // Track which camera we are using (index into _cameras).
  int _cameraIndex = 0;



  // initState runs once when the widget is inserted in the tree.
  @override
  void initState() {
    super.initState(); // Always call super to set up the base class.
    WidgetsBinding.instance.addObserver(this); // Listen for app lifecycle changes to pause or resume camera.
    _init(); // Kick off permission check and camera setup.
  }

  // Initialize permission and camera controller asynchronously.
  Future<void> _init() async {
    // Ask for camera permission at runtime. The package shows the system prompt if needed.
    final status = await Permission.camera.request();

    // If permission is denied, remember that and rebuild to show a helpful UI.
    if (!status.isGranted) {
      setState(() {
        _hasPermission = false; // No permission, so we cannot start a camera.
        //how can i print out a message to the app screen here saying we need camera permission?
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Camera permission is required to use this feature.')),
        );
      });
      return; // Stop here if we do not have permission.
    }

    // We have permission, so mark that and discover available cameras.
    _hasPermission = true;

    // Get the list of device cameras (back and front) from the plugin.
    _cameras = await availableCameras();

    // Choose the back camera if present; otherwise, fall back to the first camera.
    _cameraIndex = _cameras!.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
    if (_cameraIndex < 0) _cameraIndex = 0; // Use index 0 if a back camera is not found.

    // Build a controller for the selected camera with high resolution and without audio.
    _controller = CameraController(
      _cameras![_cameraIndex], // The chosen camera description.
      ResolutionPreset.high,   // A good balance of quality and speed for live preview.
      enableAudio: false,      // We are taking still photos, so no microphone is needed.
      imageFormatGroup: ImageFormatGroup.jpeg, // Standard photo format.
    );

    // Initialize the controller, and after it is ready set the flash mode.
    _initFuture = _controller!.initialize().then((_) async {
      
    });

    // Trigger a rebuild so FutureBuilder can show the preview when ready.
    if (mounted) {
      setState(() {});
    }
  }

  // Handle app lifecycle so the camera is released when the app goes inactive.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // If we do not have a controller yet, or it is not initialized, there is nothing to do.
    if (!mounted || _controller == null || !_controller!.value.isInitialized) return;

    // When the app goes inactive, dispose the camera to free resources.
    if (state == AppLifecycleState.inactive) {
      _controller?.dispose();
    }
    // When the app is resumed, reinitialize the camera so the preview comes back.
    else if (state == AppLifecycleState.resumed) {
      _init();
    }
  }

  // Switch between front and back cameras if the device has more than one.
  Future<void> _switchCamera() async {
    if (_cameras == null || _cameras!.length < 2) return; // Nothing to switch if only one camera.

    // Move to the next camera index, wrapping back to zero at the end.
    _cameraIndex = (_cameraIndex + 1) % _cameras!.length;

    // Dispose of the old controller before creating a new one.
    await _controller?.dispose();

    // Create and initialize a controller for the new camera.
    _controller = CameraController(_cameras![_cameraIndex], ResolutionPreset.high, enableAudio: false);
    _initFuture = _controller!.initialize();

    // Rebuild to reflect the new controller and preview.
    if (mounted) {
      setState(() {});
    }
  }


  // Capture a still image and send it to the parent with onCapture.
  Future<void> _capture() async {
    // Safety checks to avoid crashes if the controller is not ready.
    if (_controller == null || !_controller!.value.isInitialized || _controller!.value.isTakingPicture) return;

    // Take a picture. The plugin returns an XFile wrapper with the saved path.
    final XFile file = await _controller!.takePicture();

    // If the parent provided a callback, give them the file so they can save or analyze it.
    widget.onCapture?.call(file);
  }

  // Called when the widget is being temporarily removed from the tree.
  @override
  void deactivate() {
    // Pause camera streaming when navigating away to prevent buffer overflow.
    if (_controller != null && _controller!.value.isInitialized) {
      _controller!.pausePreview();
    }
    super.deactivate();
  }

  // Dispose of resources when the widget is removed.
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this); // Stop listening for lifecycle events.
    _controller?.dispose(); // Release the camera hardware.
    super.dispose(); // Complete normal dispose flow.
  }

  // Build the UI: a stack with a full screen preview and overlay controls.
  @override
  Widget build(BuildContext context) {
    // If permission is missing, show a friendly message and a way to open system settings.
    if (!_hasPermission) {
      return Center(
        child: ElevatedButton(
          
          onPressed: () => openAppSettings(), // Opens the platform settings so the user can grant the camera permission.
          child: const Text('Enable camera in Settings'),
        ),
      );
    }

    // Use FutureBuilder to wait for the controller to finish initializing.
    return FutureBuilder<void>(
      future: _initFuture, // The future set in _init() that completes once the controller is ready.
      builder: (context, snapshot) {
        // While waiting, show a progress spinner to indicate work in progress.
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        // Once ready, size the preview to cover the screen and overlay controls like Snapchat.
        return LayoutBuilder(
          builder: (context, constraints) {
            // Short variable for easier reference to the ready controller.
            final controller = _controller!;

            // Build a stack so the preview is behind and our texts and buttons float above it.
            return Stack(
              children: [
                // Positioned.fill makes the preview occupy the entire available space.
                Positioned.fill(
                  // FittedBox with BoxFit.cover scales and crops the preview so it fills the area.
                  child: FittedBox(
                    fit: BoxFit.cover, // Cover means fill while preserving aspect ratio, cropping the overflow.
                    // SizedBox sizes the child to the camera's native preview size, which FittedBox then scales.
                    child: SizedBox(
                      // previewSize is rotated, so width equals height and height equals width for portrait.
                      width: controller.value.previewSize?.height ?? constraints.maxWidth,
                      height: controller.value.previewSize?.width ?? constraints.maxHeight,
                      // CameraPreview is the actual live camera feed.
                      child: CameraPreview(controller),
                    ),
                  ),
                ),

                // A soft top gradient so white text is readable over bright backgrounds.
                Positioned.fill(
                  child: IgnorePointer(
                    // IgnorePointer lets touches pass through to the preview and buttons.
                    ignoring: true,
                    child: DecoratedBox(
                      // LinearGradient fades from black at the top to transparent in the middle and bottom.
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.center,
                          colors: [Colors.black54, Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                ),

                // Safety tip text at the top, like an overlay label.
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Text(
                        'Please avoid disturbing wildlife and do not use flash.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ),
                  ),
                ),

                // Bottom control bar with capture, and flip camera buttons.
                Positioned(
                  bottom: 120,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly, // Spread buttons evenly across the width.
                    children: [

                      IconButton(
                        icon: const Icon(Icons.upload, color: Colors.white),
                        onPressed: () {
                        },
                      ),

                      // Big capture button in the center.
                      GestureDetector(
                        onTap: _capture, // Take a photo when tapped.
                        child: Container(
                          width: 72, // A large touch target for accessibility.
                          height: 72, // Same height to make a circle.
                          decoration: BoxDecoration(
                            shape: BoxShape.circle, // Round capture button.
                            border: Border.all(color: Colors.white, width: 4), // White ring style.
                          ),
                        ),
                      ),

                      // Flip camera button to switch between front and back cameras.
                      IconButton(
                        onPressed: _switchCamera, // Switch the camera on tap.
                        icon: const Icon(Icons.cameraswitch, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}