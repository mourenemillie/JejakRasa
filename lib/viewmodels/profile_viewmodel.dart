import 'dart:io';
import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../models/user_model.dart';

enum ProfileState { idle, loading, loaded, updating, success, error }

class ProfileViewModel extends ChangeNotifier {
  ProfileState _state = ProfileState.idle;
  UserModel? _user;
  String _errorMessage = '';

  ProfileState get state => _state;
  UserModel? get user => _user;
  String get errorMessage => _errorMessage;
  bool get isLoading => _state == ProfileState.loading;
  bool get isUpdating => _state == ProfileState.updating;

  Future<void> loadProfile() async {
    _state = ProfileState.loading;
    _errorMessage = '';
    notifyListeners();

    try {
      final user = await ApiService.getProfile();
      if (user != null) {
        _user = user;
        _state = ProfileState.loaded;
      } else {
        _state = ProfileState.error;
        _errorMessage = 'Gagal memuat profil. Silakan coba lagi.';
      }
    } catch (e) {
      _state = ProfileState.error;
      _errorMessage = 'Error koneksi: $e';
    }

    notifyListeners();
  }

  Future<bool> updateProfile({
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
    _state = ProfileState.updating;
    _errorMessage = '';
    notifyListeners();

    try {
      final error = await ApiService.updateProfile(
        name: name,
        phone: phone,
        fullName: fullName,
        gender: gender,
        birthDate: birthDate,
        address: address,
        city: city,
        province: province,
        postalCode: postalCode,
      );
      if (error == null) {
        await loadProfile();
        return true;
      } else {
        _state = _user != null ? ProfileState.loaded : ProfileState.error;
        _errorMessage = error;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _state = _user != null ? ProfileState.loaded : ProfileState.error;
      _errorMessage = 'Error koneksi: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> uploadAvatar(File imageFile) async {
    _state = ProfileState.updating;
    _errorMessage = '';
    notifyListeners();

    try {
      final error = await ApiService.uploadAvatar(imageFile);
      if (error == null) {
        await loadProfile();
        return true;
      } else {
        _state = ProfileState.loaded;
        _errorMessage = error;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _state = ProfileState.loaded;
      _errorMessage = 'Error koneksi: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAvatar() async {
    _state = ProfileState.updating;
    _errorMessage = '';
    notifyListeners();

    try {
      final error = await ApiService.deleteAvatar();
      if (error == null) {
        _user = UserModel(
          name: _user?.name ?? '',
          email: _user?.email ?? '',
          phone: _user?.phone ?? '',
          fullName: _user?.fullName ?? '',
          gender: _user?.gender ?? '',
          birthDate: _user?.birthDate ?? '',
          address: _user?.address ?? '',
          city: _user?.city ?? '',
          province: _user?.province ?? '',
          postalCode: _user?.postalCode ?? '',
          token: _user?.token ?? '',
          avatarUrl: null,
        );
        _state = ProfileState.loaded;
        notifyListeners();
        return true;
      } else {
        _state = ProfileState.loaded;
        _errorMessage = error;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _state = ProfileState.loaded;
      _errorMessage = 'Error koneksi: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> logout() async {
    _state = ProfileState.loading;
    notifyListeners();
    final result = await ApiService.logout();
    _user = null;
    _state = ProfileState.idle;
    notifyListeners();
    return result;
  }

  void reset() {
    if (_state == ProfileState.error) {
      _state = _user != null ? ProfileState.loaded : ProfileState.idle;
      _errorMessage = '';
      notifyListeners();
    }
  }
}