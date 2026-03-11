import 'dart:math';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';


class FaceAuthService {
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: true, // For Blink (Eyes Open Probability)
      enableLandmarks: true,
      enableTracking: true,
      enableContours: true,
      performanceMode: FaceDetectorMode.accurate,
      minFaceSize: 0.15,
    ),
  );

  bool _canAuthenticate = false;
  
  // Liveness State
  bool _isBlinked = false;

  void reset() {
    _isBlinked = false;
    _canAuthenticate = false;
  }

  Future<Map<String, dynamic>> processImage(InputImage inputImage, {List<double>? knownEmbedding}) async {
    final faces = await _faceDetector.processImage(inputImage);

    if (faces.isEmpty) {
      return {'status': 'No Face Detected'};
    }

    if (faces.length > 1) {
      return {'status': 'Multiple Faces Detected'};
    }

    final face = faces.first;

    // 1. Liveness Check
    if (!_checkLiveness(face)) {
      return {
        'status': _isBlinked ? 'Hold still...' : 'Please Blink to Verify',
        'authenticated': false
      };
    }

    // 2. Generate Embedding
    final embedding = _getEmbedding(face);
    
    // 3. Compare if knownEmbedding is provided
    if (knownEmbedding != null) {
      final distance = _euclideanDistance(embedding, knownEmbedding);
      // Threshold is tricky for landmark heuristic. 
      // 0.1 is usually good for normalized Euclidean. Need tuning.
      // Let's use 0.15 as a safe start.
      if (distance < 0.15) {
        return {
          'status': 'Verified',
          'authenticated': true,
          'face': face,
          'embedding': embedding
        };
      } else {
        return {
            'status': 'Face Mismatch ($distance)', 
            'authenticated': false,
            'embedding': embedding
        };
      }
    }

    // Registration Mode or just Liveness Check
    return {
      'status': 'Face Detected',
      'authenticated': true, // Liveness passed
      'face': face,
      'embedding': embedding
    };
  }

  bool _checkLiveness(Face face) {
    if (_canAuthenticate) return true; // Already passed

    final double? leftOpen = face.leftEyeOpenProbability;
    final double? rightOpen = face.rightEyeOpenProbability;

    if (leftOpen != null && rightOpen != null) {
      if (leftOpen < 0.1 && rightOpen < 0.1) {
        _isBlinked = true;
      }
    }
    
    // Check Head Pose
    final double? rotY = face.headEulerAngleY; 
    final double? rotZ = face.headEulerAngleZ;
    bool isLookingStraight = (rotY != null && rotZ != null && rotY.abs() < 10 && rotZ.abs() < 10);

    if (_isBlinked && isLookingStraight) {
       _canAuthenticate = true;
       return true;
    }
    return false;
  }

  List<double> _getEmbedding(Face face) {
    // Basic Landmark Distances normalized by bounding box width
    // Points: LeftEye, RightEye, NoseBase, BottomMouth, LeftMouth, RightMouth
    final landmarks = face.landmarks;
    final leftEye = landmarks[FaceLandmarkType.leftEye];
    final rightEye = landmarks[FaceLandmarkType.rightEye];
    final nose = landmarks[FaceLandmarkType.noseBase];
    final bottomMouth = landmarks[FaceLandmarkType.bottomMouth];
    final leftMouth = landmarks[FaceLandmarkType.leftMouth];
    final rightMouth = landmarks[FaceLandmarkType.rightMouth];

    if (leftEye == null || rightEye == null || nose == null || bottomMouth == null || leftMouth == null || rightMouth == null) {
      return []; // Incomplete face
    }

    final double width = face.boundingBox.width;

    double dist(FaceLandmark p1, FaceLandmark p2) {
      final dx = p1.position.x - p2.position.x;
      final dy = p1.position.y - p2.position.y;
      return sqrt(dx*dx + dy*dy) / width;
    }

    return [
      dist(leftEye, rightEye),
      dist(leftEye, nose),
      dist(rightEye, nose),
      dist(leftMouth, rightMouth),
      dist(nose, bottomMouth),
      dist(leftEye, leftMouth),
      dist(rightEye, rightMouth),
    ];
  }
  
  double _euclideanDistance(List<double> e1, List<double> e2) {
    if (e1.length != e2.length || e1.isEmpty) return 10.0;
    double sum = 0.0;
    for (int i = 0; i < e1.length; i++) {
      sum += pow((e1[i] - e2[i]), 2);
    }
    return sqrt(sum);
  }

  void dispose() {
    _faceDetector.close();
  }
}
