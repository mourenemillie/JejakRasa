import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class ApiService {
  static const String baseUrl = 'https://mola.forloop.my.id/api';
  static const String apiKey = 'moL@-2026';

  static Map<String, String> _headers({String? token}) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'api-key': apiKey,
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  // 1. LOGIN (POST /api/login)
  static Future<bool> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: _headers(),
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body['success'] == true && body['data'] != null) {
        final String token = body['data']['token'];
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', token);
        return true;
      }
    }
    return false;
  }

  // 2. REGISTER (POST /api/register)
  static Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: _headers(),
      body: jsonEncode({
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'password_confirmation': passwordConfirmation,
      }),
    );

    final body = jsonDecode(response.body);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return null;
    }
    return body['message'] ?? 'Registrasi gagal. Periksa kembali data Anda.';
  }

 
  // 3. GET PROFILE (GET /api/profile)
  static Future<UserModel?> getProfile() async {
    final token = await getToken();
    if (token == null) return null;

    final response = await http.get(
      Uri.parse('$baseUrl/profile'),
      headers: _headers(token: token),
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      print('RESPONSE GET PROFILE: $body');

      final rawData = body['data'] ?? body;
      Map<String, dynamic> mergedData = {};

      if (rawData is Map<String, dynamic>) {
        mergedData.addAll(rawData);
        if (rawData['user'] is Map<String, dynamic>) {
          mergedData.addAll(rawData['user']);
        }
        if (rawData['profile'] is Map<String, dynamic>) {
          mergedData.addAll(rawData['profile']);
        }
        if (mergedData['profile'] is Map<String, dynamic>) {
          mergedData.addAll(mergedData['profile']);
        }
      }

      return UserModel.fromJson(mergedData);
    }
    return null;
  }
  // 4. UPDATE PROFILE (PUT /api/profile)
  static Future<String?> updateProfile({
    required String name,
    required String phone,
    required String fullName,
    required String gender,
    required String birthDate,
    required String address,
    required String city,
    required String province,
    required String postalCode,
  }) async {
    final token = await getToken();
    if (token == null) return 'Sesi tidak ditemukan, silakan login ulang.';

    final response = await http.put(
      Uri.parse('$baseUrl/profile'),
      headers: _headers(token: token),
      body: jsonEncode({
        'name': name,
        'phone': phone,
        if (fullName.isNotEmpty) 'full_name': fullName,
        if (gender.isNotEmpty) 'gender': gender,
        if (birthDate.isNotEmpty) 'birth_date': birthDate.split('T').first,
        if (address.isNotEmpty) 'address': address,
        if (city.isNotEmpty) 'city': city,
        if (province.isNotEmpty) 'province': province,
        if (postalCode.isNotEmpty) 'postal_code': postalCode,
      }),
    );

    final body = jsonDecode(response.body);
    if (response.statusCode == 200) return null;

    if (body['errors'] != null && body['errors'] is Map) {
      final firstError = (body['errors'] as Map).values.first;
      if (firstError is List && firstError.isNotEmpty) {
        return firstError.first.toString();
      }
    }
    return body['message'] ?? 'Gagal memperbarui profil (${response.statusCode}).';
  }

  // 5. UPLOAD AVATAR (POST /api/profile/avatar)
  static Future<String?> uploadAvatar(File imageFile) async {
    final token = await getToken();
    if (token == null) return 'Sesi tidak ditemukan, silakan login ulang.';

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/profile/avatar'),
    );

    request.headers.addAll({
      'Accept': 'application/json',
      'api-key': apiKey,
      'Authorization': 'Bearer $token',
    });

    request.files.add(
      await http.MultipartFile.fromPath('avatar', imageFile.path),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    final body = jsonDecode(response.body);

    if (response.statusCode == 200 || response.statusCode == 201) {
      return null;
    }
    return body['message'] ?? 'Gagal mengunggah foto profil.';
  }

  // 6. DELETE AVATAR (DELETE /api/profile/avatar)
  static Future<String?> deleteAvatar() async {
    final token = await getToken();
    if (token == null) return 'Sesi tidak ditemukan, silakan login ulang.';

    final response = await http.delete(
      Uri.parse('$baseUrl/profile/avatar'),
      headers: _headers(token: token),
    );

    final body = jsonDecode(response.body);
    if (response.statusCode == 200) return null;
    return body['message'] ?? 'Gagal menghapus foto profil.';
  }

  // 7. LOGOUT (POST /api/logout)
  static Future<bool> logout() async {
    final token = await getToken();
    if (token == null) return true;

    try {
      await http.post(
        Uri.parse('$baseUrl/logout'),
        headers: _headers(token: token),
      );
    } catch (_) {}

    await clearToken();
    return true;
  }
}