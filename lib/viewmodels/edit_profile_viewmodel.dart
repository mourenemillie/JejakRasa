import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import 'base_viewmodel.dart';

class EditProfileViewModel extends ChangeNotifier
    with SafeNotifier, AvatarViewModelMixin {
  UserModel user;
  String? gender;
  @override
  bool isLoading = false;
  @override
  String? errorMessage;

  @override
  UserModel? get currentUser => user;

  @override
  set currentUser(UserModel? value) {
    if (value != null) user = value;
  }

  EditProfileViewModel(this.user)
      : gender = (user.gender == 'male' || user.gender == 'female')
            ? user.gender
            : null;

  void setGender(String? value) {
    gender = value;
    notifyListeners();
  }

  /// return true kalau berhasil disimpan
  Future<bool> save({
    required String name,
    required String phone,
    String? fullName,
    String? birthDate,
    String? address,
    String? city,
    String? province,
    String? postalCode,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    // Hanya kirim field yang terisi
    final data = <String, dynamic>{
      'name': name.trim(),
      'phone': phone.trim(),
    };
    void put(String key, String? value) {
      if (value != null && value.trim().isNotEmpty) data[key] = value.trim();
    }

    put('full_name', fullName);
    put('birth_date', birthDate);
    put('address', address);
    put('city', city);
    put('province', province);
    put('postal_code', postalCode);
    if (gender != null) data['gender'] = gender;

    try {
      await ApiService.instance.updateProfile(data);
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
