class Config {
  // Use 10.0.2.2 for Android Emulator.
  // Use http://localhost:3000 for iOS Simulator or Web.
  // Use your machine's LAN IP (e.g. 192.168.1.X) for physical devices.
  static const String baseUrl = 'http://10.0.2.2:3000';
  
  static const Map<String, String> headers = {
    'Content-Type': 'application/json',
  };
}
