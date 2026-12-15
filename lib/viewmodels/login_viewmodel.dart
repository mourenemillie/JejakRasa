import 'package:flutter/foundation.dart';

import '../services/api_service.dart';
import 'base_viewmodel.dart';

class LoginViewModel extends ChangeNotifier with SafeNotifier {
  bool isLoading = false;
  bool obscurePassword = true;
  String? errorMessage;

  void togglePassword() {
    obscurePassword = !obscurePassword;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await ApiService.instance.login(email.trim(), password);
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
