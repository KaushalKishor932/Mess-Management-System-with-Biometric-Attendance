import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config.dart';

class AuthService {
  final String baseUrl = Config.baseUrl; // Emulator localhost
  final _storage = const FlutterSecureStorage();

  Future<String> getDeviceUuid() async {
    String? deviceId = await _storage.read(key: 'device_uuid');
    if (deviceId == null) {
      deviceId = const Uuid().v4();
      await _storage.write(key: 'device_uuid', value: deviceId);
    }
    return deviceId;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final deviceId = await getDeviceUuid();

    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
        'device_id': deviceId,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      await _storage.write(key: 'jwt_token', value: data['token']);
      await _storage.write(key: 'user_role', value: data['user']['role']);
      return {'success': true, 'user': data['user']};
    } else {
      final error = jsonDecode(response.body);
      return {'success': false, 'message': error['error']};
    }
  }

  Future<void> logout() async {
    await _storage.delete(key: 'jwt_token');
    await _storage.delete(key: 'user_role');
  }

  Future<String?> getToken() async {
    return await _storage.read(key: 'jwt_token');
  }

  Future<bool> registerFace(String userId, List<double> embedding) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/users/register-face'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'embedding': embedding,
        'user_id': userId,
      }),
    );
    return response.statusCode == 200;
  }

  Future<List<double>?> getFaceEmbedding(String userId) async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/users/$userId/embedding'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return List<double>.from(data['embedding']);
    }
    return null;
  }
}
