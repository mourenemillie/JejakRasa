import 'package:flutter/foundation.dart';
import '../services/api_service.dart';

class SplashViewModel extends ChangeNotifier {
  /// Mengecek status login user.
  /// Mengembalikan '/home' jika token valid, atau '/login' jika belum/kadaluarsa.
  Future<String> checkAuthStatus({
    Duration minDelay = const Duration(seconds: 2),
  }) async {
    if (minDelay > Duration.zero) {
      await Future.delayed(minDelay);
    }

    final token = await ApiService.getToken();
    if (token == null || token.isEmpty) {
      return '/login';
    }

    // Opsional tapi aman: cek apakah token masih aktif di server
    try {
      final user = await ApiService.getProfile();
      if (user != null) {
        return '/home';
      } else {
        await ApiService.clearToken();
        return '/login';
      }
    } catch (_) {
      // Jika koneksi bermasalah tapi token lokal ada, tetap lanjut ke home
      return '/home';
    }
  }
}