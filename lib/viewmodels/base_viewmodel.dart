import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/api_service.dart';

/// Mencegah error "notifyListeners() called after dispose()".
/// Bisa terjadi kalau token expired -> user dilempar ke login saat
/// request masih berjalan dan halaman lama sudah ditutup.
mixin SafeNotifier on ChangeNotifier {
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }
}

/// Helper bersama untuk upload dan hapus foto profil pada ViewModel.
mixin AvatarViewModelMixin on SafeNotifier {
  UserModel? get currentUser;
  set currentUser(UserModel? value);
  bool get isLoading;
  set isLoading(bool value);
  String? get errorMessage;
  set errorMessage(String? value);

  Future<bool> uploadAvatar(List<int> bytes, String filename) =>
      _runAvatarRequest(
        () => ApiService.instance.uploadAvatar(bytes, filename),
        requireAvatar: true,
      );

  Future<bool> deleteAvatar() =>
      _runAvatarRequest(() => ApiService.instance.deleteAvatar());

  Future<bool> _runAvatarRequest(
    Future<UserModel> Function() request, {
    bool requireAvatar = false,
  }) async {
    final previousUrl = currentUser?.avatar;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final updated = await request();
      if (previousUrl != null && previousUrl.startsWith('http')) {
        await NetworkImage(previousUrl).evict();
      }
      final newUrl = updated.avatar;
      if (newUrl != null && newUrl.startsWith('http')) {
        await NetworkImage(newUrl).evict();
      }
      currentUser = updated;
      if (requireAvatar && (newUrl == null || newUrl.isEmpty)) {
        errorMessage =
            'Upload berhasil, tapi URL foto tidak diterima dari server.';
        isLoading = false;
        notifyListeners();
        return false;
      }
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
