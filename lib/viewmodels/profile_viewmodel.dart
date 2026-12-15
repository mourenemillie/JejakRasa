import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import 'base_viewmodel.dart';

class ProfileViewModel extends ChangeNotifier
    with SafeNotifier, AvatarViewModelMixin {
  UserModel? user;
  @override
  bool isLoading = false;
  @override
  String? errorMessage;

  @override
  UserModel? get currentUser => user;

  @override
  set currentUser(UserModel? value) => user = value;

  /// Sinkronkan ulang data user dari local storage tanpa request jaringan.
  Future<void> syncFromLocal() async {
    user = await SessionService.getUser();
    notifyListeners();
  }

  /// Tampilkan data dari local storage dulu (cepat, bisa offline),
  /// lalu perbarui dari server.
  Future<void> load() async {
    user = await SessionService.getUser();
    notifyListeners();
    await refresh();
  }

  Future<void> refresh() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      user = await ApiService.instance.fetchProfile();
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> logout() => ApiService.instance.logout();
}
