import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../services/face_auth_service.dart';
import '../services/auth_service.dart';

class FaceScanScreen extends StatefulWidget {
  final String mode; // 'register' or 'verify'
  final String userId;

  const FaceScanScreen({
    super.key, 
    this.mode = 'verify', 
    required this.userId
  });

  @override
  State<FaceScanScreen> createState() => _FaceScanScreenState();
}

class _FaceScanScreenState extends State<FaceScanScreen> {
  CameraController? _controller;
  final FaceAuthService _faceAuthService = FaceAuthService();
  final AuthService _authService = AuthService();
  
  bool _isBusy = false;
  String _status = 'Initializing...';
  List<CameraDescription> cameras = [];
  List<double>? _knownEmbedding;
  bool _isLoadingEmbedding = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    if (widget.mode == 'verify') {
      setState(() => _isLoadingEmbedding = true);
      _status = 'Fetching Face Data...';
      _knownEmbedding = await _authService.getFaceEmbedding(widget.userId);
      setState(() => _isLoadingEmbedding = false);
      
      if (_knownEmbedding == null) {
        _status = 'Face not registered for this user.';
        return; // Don't start camera if no data
      }
    }
    await _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    cameras = await availableCameras();
    // Use front camera
    final frontCamera = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    _controller = CameraController(
      frontCamera,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await _controller!.initialize();
    if (!mounted) return;
    
    setState(() {});
    
    _controller!.startImageStream(_processCameraImage);
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isBusy || _isLoadingEmbedding) return;
    if (widget.mode == 'verify' && _knownEmbedding == null) return;
    
    _isBusy = true;

    final WriteBuffer allBytes = WriteBuffer();
    for (Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    final Size imageSize = Size(image.width.toDouble(), image.height.toDouble());
    const InputImageRotation imageRotation = InputImageRotation.rotation270deg; 
    const InputImageFormat inputImageFormat = InputImageFormat.nv21; 

    // InputImageMetadata in newer versions
    final inputImageMetadata = InputImageMetadata(
      size: imageSize,
      rotation: imageRotation,
      format: inputImageFormat,
      bytesPerRow: image.planes.first.bytesPerRow,
    );

    final InputImage inputImage = InputImage.fromBytes(
      bytes: bytes, 
      metadata: inputImageMetadata,
    );

    final result = await _faceAuthService.processImage(
      inputImage,
      knownEmbedding: widget.mode == 'verify' ? _knownEmbedding : null
    );

    if (mounted) {
      setState(() {
        if (result.containsKey('status')) {
           _status = result['status'];
        }
      });

      if (result['authenticated'] == true) {
        await _controller!.stopImageStream();
        
        if (widget.mode == 'register') {
           // Register the face
           setState(() => _status = 'Registering Face...');
           bool success = await _authService.registerFace(widget.userId, result['embedding']);
           if (!mounted) return;
           Navigator.pop(context, success);
        } else {
           // Verify success
           if (!mounted) return;
           Navigator.pop(context, true);
        }
      }
    }

    _isBusy = false;
  }

  @override
  void dispose() {
    _controller?.dispose();
    _faceAuthService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingEmbedding) {
      return const Scaffold(
        backgroundColor: Color(0xFF0F172A),
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    
    if (widget.mode == 'verify' && _knownEmbedding == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.face_retouching_off_rounded, size: 64, color: Colors.red),
                ),
                const SizedBox(height: 32),
                Text(
                  'Biometric Data Missing',
                  style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'We couldn\'t find face data for ${widget.userId}. Please register the student\'s face first.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Back to Dashboard'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_controller == null || !_controller!.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Color(0xFF0F172A),
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera Preview (Background)
          LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              var scale = size.aspectRatio * _controller!.value.aspectRatio;
              if (scale < 1) scale = 1 / scale;
              
              return Transform.scale(
                scale: scale,
                child: Center(
                  child: CameraPreview(_controller!),
                ),
              );
            },
          ),
          
          // Biometric Scan Overlays
          CustomPaint(
            painter: FaceOverlayPainter(
              status: _status,
              isAuthenticating: _isBusy,
            ),
          ),

          // Header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 48, 16, 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.7),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.mode == 'register' ? 'Register Biometrics' : 'Face Verification',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Footer Feedback
          Positioned(
            bottom: 40,
            left: 24,
            right: 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Scan Status Bubble
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (_status.contains('Success') || _status.contains('Match'))
                              ? Colors.green.withValues(alpha: 0.1)
                              : const Color(0xFFF1F5F9),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          (_status.contains('Success') || _status.contains('Match'))
                              ? Icons.check_circle_rounded
                              : Icons.biometric_setup_rounded,
                          color: (_status.contains('Success') || _status.contains('Match'))
                              ? Colors.green
                              : const Color(0xFF3B82F6),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isBusy ? 'Analyzing...' : 'Scanner Status',
                              style: GoogleFonts.inter(
                                color: const Color(0xFF64748B),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _status,
                              style: GoogleFonts.outfit(
                                color: const Color(0xFF0F172A),
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Tip text
                Text(
                  widget.mode == 'register' 
                      ? 'Ensure good lighting and hold steady' 
                      : 'Look directly at the scanner',
                  style: GoogleFonts.inter(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FaceOverlayPainter extends CustomPainter {
  final String status;
  final bool isAuthenticating;

  FaceOverlayPainter({required this.status, required this.isAuthenticating});

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final center = Offset(width / 2, height / 2.2);
    final radius = width * 0.38;

    // Dark Background Mask
    final backgroundPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, width, height))
      ..addOval(Rect.fromCircle(center: center, radius: radius))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, backgroundPaint);

    // Glowing Scanner Border
    final isSuccess = status.contains('Success') || status.contains('Match');
    final accentColor = isSuccess ? Colors.greenAccent : (isAuthenticating ? Colors.blueAccent : Colors.white38);

    final borderPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    // Draw Scan Circle Border
    canvas.drawCircle(center, radius, borderPaint);

    // Draw Biometric Corner Accents
    final accentPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    final arcSpan = 0.4;
    
    // Top Left
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), 3.14 + 0.5, arcSpan, false, accentPaint);
    // Top Right
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -0.5, arcSpan, false, accentPaint);
    // Bottom Left
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), 3.14 - 0.5 - arcSpan, arcSpan, false, accentPaint);
    // Bottom Right
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), 0.5, arcSpan, false, accentPaint);
    
    // Subtle Pulse Glow
    if (isAuthenticating) {
       final glowPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.2)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
       canvas.drawCircle(center, radius, glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant FaceOverlayPainter oldDelegate) => 
    oldDelegate.status != status || oldDelegate.isAuthenticating != isAuthenticating;
}
