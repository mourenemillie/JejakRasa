import 'package:flutter/foundation.dart';

import '../services/api_service.dart';
import 'base_viewmodel.dart';

class RegisterViewModel extends ChangeNotifier with SafeNotifier {
  bool isLoading = false;
  bool obscurePassword = true;
  String? errorMessage;

  void togglePassword() {
    obscurePassword = !obscurePassword;
    notifyListeners();
  }

  Future<bool> register({
    required String name,
    required String email,
    String? phone, // 1. Hapus 'required' dan ubah menjadi nullable (String?)
    required String password,
    required String passwordConfirmation,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await ApiService.instance.register(
        name: name.trim(),
        email: email.trim(),
        phone: phone?.trim(), // 2. Gunakan '?.' karena phone sekarang bisa null
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
      isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
