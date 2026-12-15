import 'package:flutter/foundation.dart';

import '../services/api_service.dart';
import '../services/session_service.dart';

class SplashViewModel extends ChangeNotifier {
  /// Menentukan halaman tujuan setelah splash.
  /// return '/home' kalau sudah login, '/login' kalau belum.
  Future<String> decideRoute() async {
    // Tahan minimal 2 detik supaya animasi lottie sempat terlihat
    final loggedInFuture = ApiService.instance.isLoggedIn();
    await Future.delayed(const Duration(seconds: 2));
    final loggedIn = await loggedInFuture;

    if (loggedIn) {
      _refreshInBackground(); // sengaja tidak di-await
      final user = await SessionService.getUser();
      return user?.isAdmin == true ? '/admin' : '/home';
    }
    return '/login';
  }

  /// Cek token masih valid + refresh data user di belakang layar.
  /// Kalau expired (401), interceptor otomatis logout & ke halaman login.
  Future<void> _refreshInBackground() async {
    try {
      await ApiService.instance.fetchProfile();
    } catch (_) {}
  }
}
