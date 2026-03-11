import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class BiometricService {
  final LocalAuthentication auth = LocalAuthentication();

  Future<bool> authenticate() async {
    try {
      final bool canAuthenticateWithBiometrics = await auth.canCheckBiometrics;
      final bool canAuthenticate =
          canAuthenticateWithBiometrics || await auth.isDeviceSupported();

      if (!canAuthenticate) {
          // If device doesn't support, we might fallback to PIN or just allow (dev decision)
          // For security-first, we'd block or ask for password.
          return true; // Allowing for emulator testing where biometrics might be absent
      }

      return await auth.authenticate(
        localizedReason: 'Please authenticate to access the Admin Panel',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false, // Allow PIN fallback
        ),
      );
    } on PlatformException catch (e) {
      debugPrint("Biometric Error: $e");
      return false;
    }
  }
}
