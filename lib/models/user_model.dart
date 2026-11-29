class UserModel {
  final String name;
  final String email;
  final String phone;
  final String fullName;
  final String gender;
  final String birthDate;
  final String address;
  final String city;
  final String province;
  final String postalCode;
  final String token;
  final String? avatarUrl;

  UserModel({
    required this.name,
    required this.email,
    required this.phone,
    this.fullName = '',
    this.gender = '',
    this.birthDate = '',
    this.address = '',
    this.city = '',
    this.province = '',
    this.postalCode = '',
    required this.token,
    this.avatarUrl,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawAvatar = (json['avatar_url'] ?? json['avatar'])?.toString();
    String? resolvedAvatar;

    if (rawAvatar != null && rawAvatar.isNotEmpty) {
      resolvedAvatar = rawAvatar.startsWith('http')
          ? rawAvatar
          : 'https://mola.forloop.my.id/storage/$rawAvatar';
    }

    return UserModel(
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      fullName: json['full_name'] ?? '',
      gender: json['gender'] ?? '',
      birthDate: (json['birth_date'] ?? '').toString().split('T').first,
      address: json['address'] ?? '',
      city: json['city'] ?? '',
      province: json['province'] ?? '',
      postalCode: json['postal_code'] ?? '',
      token: json['token'] ?? '',
      avatarUrl: resolvedAvatar,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'full_name': fullName,
      'gender': gender,
      'birth_date': birthDate,
      'address': address,
      'city': city,
      'province': province,
      'postal_code': postalCode,
      'token': token,
      'avatar_url': avatarUrl,
    };
  }
}