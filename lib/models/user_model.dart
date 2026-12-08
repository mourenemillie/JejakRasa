/// Gabungan data akun (/profile -> user) dan data profil (/profile -> profile).
/// Semua field ini yang disimpan ke local storage.
class UserModel {
  static const String baseUrl = 'https://mola.forloop.my.id';

  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? role;
  final String? fullName;
  final String? gender;
  final String? birthDate;
  final String? avatar;
  final String? address;
  final String? city;
  final String? province;
  final String? postalCode;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.role,
    this.fullName,
    this.gender,
    this.birthDate,
    this.avatar,
    this.address,
    this.city,
    this.province,
    this.postalCode,
  });

  /// String kosong / "null" dijadikan null supaya aman (terutama untuk phone yang unik).
  static String? _s(dynamic v) {
    final t = v?.toString().trim();
    if (t == null || t.isEmpty || t == 'null') return null;
    return t;
  }

  /// "1998-05-14T00:00:00.000000Z" -> "1998-05-14"
  static String? _date(dynamic v) => _s(v)?.split('T').first;

  /// Dari respons API: data['user'] + data['profile'] (profile boleh null).
  factory UserModel.fromApi(
    Map<String, dynamic> user,
    Map<String, dynamic>? profile,
  ) {
    final effectiveProfile = profile ??
        (user['profile'] is Map
            ? Map<String, dynamic>.from(user['profile'] as Map)
            : null);

    final rawAvatar = _s(
      effectiveProfile?['avatar_url'] ??
          effectiveProfile?['avatar'] ??
          user['avatar_url'] ??
          user['avatar'],
    );

    return UserModel(
      id: (user['id'] as num?)?.toInt() ?? 0,
      name: user['name']?.toString() ?? '',
      email: user['email']?.toString() ?? '',
      phone: _s(user['phone']),
      role: _s(user['role']),
      fullName: _s(effectiveProfile?['full_name']),
      gender: _s(effectiveProfile?['gender']),
      birthDate: _date(effectiveProfile?['birth_date']),
      avatar: resolveAvatarUrl(rawAvatar),
      address: _s(effectiveProfile?['address']),
      city: _s(effectiveProfile?['city']),
      province: _s(effectiveProfile?['province']),
      postalCode: _s(effectiveProfile?['postal_code']),
    );
  }

  /// Dari JSON yang tersimpan di local storage.
  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: (j['id'] as num?)?.toInt() ?? 0,
        name: j['name']?.toString() ?? '',
        email: j['email']?.toString() ?? '',
        phone: _s(j['phone']),
        role: _s(j['role']),
        fullName: _s(j['full_name']),
        gender: _s(j['gender']),
        birthDate: _date(j['birth_date']),
        avatar: _s(j['avatar']),
        address: _s(j['address']),
        city: _s(j['city']),
        province: _s(j['province']),
        postalCode: _s(j['postal_code']),
      );

  static String? resolveAvatarUrl(String? rawAvatar) {
    final trimmed = _s(rawAvatar);
    if (trimmed == null) return null;

    if (trimmed.startsWith('http://mola.forloop.my.id')) {
      return trimmed.replaceFirst('http://', 'https://');
    }
    if (trimmed.startsWith('http')) return trimmed;
    if (trimmed.startsWith('/storage/')) return '$baseUrl$trimmed';
    if (trimmed.startsWith('storage/')) return '$baseUrl/$trimmed';
    if (trimmed.startsWith('/')) return '$baseUrl/storage$trimmed';
    return '$baseUrl/storage/$trimmed';
  }

  UserModel copyWith({
    String? name,
    String? email,
    String? phone,
    String? fullName,
    String? gender,
    String? birthDate,
    String? address,
    String? city,
    String? province,
    String? postalCode,
    String? avatar,
    bool clearAvatar = false,
  }) =>
      UserModel(
        id: id,
        name: name ?? this.name,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        role: role,
        fullName: fullName ?? this.fullName,
        gender: gender ?? this.gender,
        birthDate: birthDate ?? this.birthDate,
        avatar: clearAvatar ? null : (avatar ?? this.avatar),
        address: address ?? this.address,
        city: city ?? this.city,
        province: province ?? this.province,
        postalCode: postalCode ?? this.postalCode,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
        'full_name': fullName,
        'gender': gender,
        'birth_date': birthDate,
        'avatar': avatar,
        'address': address,
        'city': city,
        'province': province,
        'postal_code': postalCode,
      };
}