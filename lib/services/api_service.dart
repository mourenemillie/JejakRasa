import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../config/app_config.dart';
import 'session_service.dart';

/// Dipasang di MaterialApp(navigatorKey: navigatorKey) supaya auto-logout
/// bisa pindah ke halaman login dari mana saja (tanpa BuildContext).
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  // 401 di endpoint ini BUKAN berarti token expired
  // (login salah password juga balas 401).
  static const _skipAutoLogout = ['/login', '/register', '/logout'];

  // Batas maksimal ukuran avatar: 2 MB
  static const int maxAvatarBytes = 2 * 1024 * 1024;

  late final Dio dio =
      Dio(
          BaseOptions(
            baseUrl: 'https://mola.forloop.my.id/api',
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 15),
            headers: {
              'Accept': 'application/json',
              'api-key': AppConfig.apiKey,
            },
          ),
        )
        ..interceptors.add(
          InterceptorsWrapper(
            // Tempel token otomatis di setiap request
            onRequest: (options, handler) async {
              final token = await SessionService.getToken();
              if (token != null) {
                options.headers['Authorization'] = 'Bearer $token';
              }
              handler.next(options);
            },
            // Token expired -> hapus sesi & lempar ke login
            onError: (e, handler) async {
              final is401 = e.response?.statusCode == 401;
              final skip = _skipAutoLogout.contains(e.requestOptions.path);
              if (is401 && !skip) {
                await SessionService.clear();
                navigatorKey.currentState?.pushNamedAndRemoveUntil(
                  '/login',
                  (route) => false,
                );
                final ctx = navigatorKey.currentContext;
                if (ctx != null && ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Sesi habis, silakan login kembali.'),
                    ),
                  );
                }
              }
              handler.next(e);
            },
          ),
        );

  // ---------------- AUTH ----------------

  Future<void> register({
    required String name,
    required String email,
    String? phone, // opsional
    required String password,
    required String passwordConfirmation,
  }) async {
    final body = <String, dynamic>{
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
      'password_confirmation': passwordConfirmation,
    };
    final p = phone?.trim();
    if (p != null && p.isNotEmpty) body['phone'] = p;

    await dio.post('/register', data: body);
  }

  /// Login -> simpan token -> simpan data awal user (jika ada) -> ambil /profile -> simpan seluruh data user.
  Future<UserModel> login(String email, String password) async {
    final res = await dio.post(
      '/login',
      data: {'email': email, 'password': password},
    );
    final data = res.data['data'] as Map;
    await SessionService.saveToken(data['token'].toString());

    UserModel? initialUser;
    if (data['user'] is Map) {
      initialUser = UserModel.fromApi(
        Map<String, dynamic>.from(data['user'] as Map),
        data['profile'] is Map
            ? Map<String, dynamic>.from(data['profile'] as Map)
            : null,
      );
      await SessionService.saveUser(initialUser);
    }

    try {
      return await fetchProfile();
    } on DioException {
      if (initialUser != null) return initialUser;
      rethrow;
    }
  }

  /// GET /profile, lalu simpan ulang data terbaru ke local storage.
  Future<UserModel> fetchProfile() async {
    final res = await dio.get('/profile');
    final rawRoot = res.data is Map
        ? Map<String, dynamic>.from(res.data as Map)
        : <String, dynamic>{};
    final data = rawRoot['data'] is Map
        ? Map<String, dynamic>.from(rawRoot['data'] as Map)
        : rawRoot;
    final userMap = data['user'] is Map
        ? Map<String, dynamic>.from(data['user'] as Map)
        : data;
    final profileMap = data['profile'] is Map
        ? Map<String, dynamic>.from(data['profile'] as Map)
        : <String, dynamic>{};
    // Pastikan avatar tetap terbaca jika API menaruhnya di root data['avatar'] / data['avatar_url'].
    if (profileMap['avatar_url'] == null && data['avatar_url'] != null) {
      profileMap['avatar_url'] = data['avatar_url'];
    }
    if (profileMap['avatar'] == null && data['avatar'] != null) {
      profileMap['avatar'] = data['avatar'];
    }
    final user = UserModel.fromApi(
      userMap,
      profileMap.isEmpty ? null : profileMap,
    );
    await SessionService.saveUser(user);
    return user;
  }

  /// PUT /profile lalu ambil ulang data terbaru supaya local storage ikut update.
  Future<UserModel> updateProfile(Map<String, dynamic> data) async {
    await dio.put('/profile', data: data);
    return fetchProfile();
  }

  /// POST /profile/avatar -> upload/ubah foto profil lalu simpan data terbaru.
  Future<UserModel> uploadAvatar(List<int> bytes, String filename) async {
    final trimmed = filename.trim();
    final lower = trimmed.toLowerCase();
    String ext = 'jpg';
    String subtype = 'jpeg';

    if (lower.endsWith('.png')) {
      ext = 'png';
      subtype = 'png';
    } else if (lower.endsWith('.webp')) {
      ext = 'webp';
      subtype = 'webp';
    } else if (lower.endsWith('.jpeg')) {
      ext = 'jpeg';
      subtype = 'jpeg';
    }

    final safeName = 'avatar.$ext';

    final formData = FormData.fromMap({
      'avatar': MultipartFile.fromBytes(
        bytes,
        filename: safeName,
        contentType: DioMediaType('image', subtype),
      ),
    });

    final uploadRes = await dio.post('/profile/avatar', data: formData);
    var user = await fetchProfile();
    if (user.avatar == null || user.avatar!.isEmpty) {
      final resMap = uploadRes.data is Map
          ? Map<String, dynamic>.from(uploadRes.data as Map)
          : const <String, dynamic>{};
      final dataMap = resMap['data'] is Map
          ? Map<String, dynamic>.from(resMap['data'] as Map)
          : resMap;
      final fallbackRaw =
          (dataMap['avatar_url'] ??
                  dataMap['avatar'] ??
                  dataMap['url'] ??
                  (dataMap['profile'] is Map
                      ? (dataMap['profile']['avatar_url'] ??
                            dataMap['profile']['avatar'])
                      : null) ??
                  (dataMap['user'] is Map
                      ? (dataMap['user']['avatar_url'] ??
                            dataMap['user']['avatar'])
                      : null))
              ?.toString();
      final resolved = UserModel.resolveAvatarUrl(fallbackRaw);
      if (resolved != null) {
        user = user.copyWith(avatar: resolved);
        await SessionService.saveUser(user);
      }
    }
    return user;
  }

  /// DELETE /profile/avatar -> hapus foto profil lalu simpan data terbaru.
  Future<UserModel> deleteAvatar() async {
    await dio.delete('/profile/avatar');
    return fetchProfile();
  }

  /// Apa pun hasil request-nya, data lokal tetap dihapus.
  Future<void> logout() async {
    try {
      await dio.post('/logout');
    } catch (_) {
      // token mungkin sudah expired / tidak ada internet -> abaikan
    } finally {
      await SessionService.clear();
    }
  }

  Future<bool> isLoggedIn() async {
    final token = await SessionService.getToken();
    return token != null && token.isNotEmpty;
  }

  // ---------------- DEBUG (sementara) ----------------

  /// Cek isi respons endpoint /notifications dan /histories di server.
  /// Hapus kalau sudah selesai tes.
  Future<void> debugNotifications() async {
    for (final path in ['/notifications', '/histories']) {
      try {
        final res = await dio.get(path);
        debugPrint('=== GET $path (${res.statusCode}) ===');
        debugPrint(res.data.toString());
      } catch (e) {
        debugPrint('=== GET $path GAGAL: $e ===');
      }
    }
  }

  /// Masukkan satu produk ke keranjang server, kosongkan lagi, lalu cek
  /// /notifications dan /histories. Hapus kalau sudah selesai tes.
  Future<void> debugTrigger() async {
    Future<void> show(String label, Future<Response> Function() call) async {
      try {
        final res = await call();
        debugPrint('=== $label (${res.statusCode}) ===');
        debugPrint(res.data.toString());
      } catch (e) {
        debugPrint('=== $label GAGAL: $e ===');
      }
    }

    // Ambil satu produk yang ada untuk dimasukkan ke keranjang server
    final prod = await dio.get('/products', queryParameters: {'per_page': 1});
    final id = (prod.data['data'] as List).first['id'];

    await show('POST /cart/items', () => dio.post(
          '/cart/items',
          data: {'product_id': id, 'quantity': 1},
        ));
    await show('DELETE /cart', () => dio.delete('/cart'));
    await debugNotifications();
  }

  // ---------------- UTIL ----------------

  /// Panggil method ini di ViewModel / Screen sebelum memanggil uploadAvatar().
  /// Mengembalikan null jika valid, atau pesan error string jika format/ukuran ditolak.
  static String? validateAvatar(List<int> bytes, String filename) {
    final lower = filename.trim().toLowerCase();
    final isAllowed =
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp');

    if (!isAllowed) {
      return 'Format foto harus JPG, JPEG, PNG, atau WEBP.';
    }
    if (bytes.length > maxAvatarBytes) {
      return 'Maksimal 2 MB';
    }
    return null;
  }

  static String errorMessage(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map) {
        final errors = data['errors'];
        if (errors is Map && errors.isNotEmpty) {
          final first = errors.values.first;
          if (first is List && first.isNotEmpty) return first.first.toString();
        }
        if (data['message'] != null &&
            data['message'].toString().trim().isNotEmpty) {
          return data['message'].toString();
        }
      }
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout) {
        return 'Tidak ada koneksi internet.';
      }
      if (e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return 'Koneksi timeout, coba lagi.';
      }
      final code = e.response?.statusCode;
      if (code != null) {
        return 'Gagal ($code), coba lagi.';
      }
    }
    return 'Terjadi kesalahan, coba lagi.';
  }
}