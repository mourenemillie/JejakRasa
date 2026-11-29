import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../viewmodels/profile_viewmodel.dart';
import '../theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _fullNameCtrl = TextEditingController();
  final _birthDateCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _provinceCtrl = TextEditingController();
  final _postalCodeCtrl = TextEditingController();
  String _gender = 'male';

  final _picker = ImagePicker();
  bool _isEditing = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _fullNameCtrl.dispose();
    _birthDateCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _provinceCtrl.dispose();
    _postalCodeCtrl.dispose();
    super.dispose();
  }

  void _syncFields(ProfileViewModel vm) {
    final u = vm.user;
    if (u != null) {
      _nameCtrl.text = u.name;
      _phoneCtrl.text = u.phone;
      _fullNameCtrl.text = u.fullName;
      _gender = (u.gender == 'female') ? 'female' : 'male';
      _birthDateCtrl.text = u.birthDate;
      _addressCtrl.text = u.address;
      _cityCtrl.text = u.city;
      _provinceCtrl.text = u.province;
      _postalCodeCtrl.text = u.postalCode;
    }
  }

  Future<void> _save(ProfileViewModel vm) async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await vm.updateProfile(
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      fullName: _fullNameCtrl.text.trim(),
      gender: _gender,
      birthDate: _birthDateCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      province: _provinceCtrl.text.trim(),
      postalCode: _postalCodeCtrl.text.trim(),
    );
    if (!mounted) return;
    if (ok) setState(() => _isEditing = false);
    _showMsg(ok ? 'Profil diperbarui!' : vm.errorMessage, ok);
  }

  void _showMsg(String msg, bool ok) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: ok ? AppColors.primary : AppColors.accent,
      ),
    );
  }

  void _showAvatarMenu(ProfileViewModel vm, bool hasAvatar) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Upload Foto (Galeri)'),
              onTap: () async {
                Navigator.pop(ctx);
                final file = await _picker.pickImage(
                  source: ImageSource.gallery,
                  imageQuality: 80,
                );
                if (file != null) {
                  final ok = await vm.uploadAvatar(File(file.path));
                  if (mounted) _showMsg(ok ? 'Avatar diupload!' : vm.errorMessage, ok);
                }
              },
            ),
            if (hasAvatar)
              ListTile(
                leading: const Icon(Icons.delete, color: AppColors.accent),
                title: const Text('Hapus Foto', style: TextStyle(color: AppColors.accent)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final ok = await vm.deleteAvatar();
                  if (mounted) _showMsg(ok ? 'Avatar dihapus!' : vm.errorMessage, ok);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _logout(ProfileViewModel vm) async {
    await vm.logout();
    if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ProfileViewModel()..loadProfile(),
      child: Consumer<ProfileViewModel>(
        builder: (context, vm, _) {
          if (vm.state == ProfileState.loaded && !_isEditing) {
            WidgetsBinding.instance.addPostFrameCallback((_) => _syncFields(vm));
          }
          return Scaffold(
            appBar: AppBar(
              title: const Text('Profil Saya', style: TextStyle(fontWeight: FontWeight.bold)),
              actions: [
                if (vm.state == ProfileState.loaded)
                  IconButton(
                    icon: Icon(_isEditing ? Icons.close : Icons.edit_outlined),
                    onPressed: () {
                      _syncFields(vm);
                      setState(() => _isEditing = !_isEditing);
                    },
                  ),
              ],
            ),
            body: SafeArea(child: _buildBody(vm)),
          );
        },
      ),
    );
  }

  Widget _buildBody(ProfileViewModel vm) {
    if (vm.isLoading) return const Center(child: CircularProgressIndicator());
    final user = vm.user;
    if (user == null) {
      return Center(
        child: ElevatedButton(onPressed: vm.loadProfile, child: const Text('Muat Ulang')),
      );
    }

    final hasAvatar = user.avatarUrl != null && user.avatarUrl!.isNotEmpty;
    final initials = user.name.isNotEmpty ? user.name[0].toUpperCase() : '?';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            GestureDetector(
              onTap: () => _showAvatarMenu(vm, hasAvatar),
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.primary,
                    backgroundImage: hasAvatar ? NetworkImage(user.avatarUrl!) : null,
                    child: !hasAvatar
                        ? Text(initials, style: const TextStyle(fontSize: 30, color: Colors.white))
                        : null,
                  ),
                  const CircleAvatar(
                    radius: 14,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.camera_alt, size: 16, color: AppColors.primary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(user.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text(user.email, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 20),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: _isEditing
                      ? [
                          _input(_nameCtrl, 'Username / Nama Panggilan', required: true),
                          _input(_fullNameCtrl, 'Nama Lengkap'),
                          _input(_phoneCtrl, 'Nomor HP', type: TextInputType.phone),
                          DropdownButtonFormField<String>(
                            value: _gender,
                            decoration: const InputDecoration(labelText: 'Jenis Kelamin'),
                            items: const [
                              DropdownMenuItem(value: 'male', child: Text('Laki-laki (male)')),
                              DropdownMenuItem(value: 'female', child: Text('Perempuan (female)')),
                            ],
                            onChanged: (v) => setState(() => _gender = v ?? 'male'),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _birthDateCtrl,
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: 'Tanggal Lahir',
                              suffixIcon: Icon(Icons.calendar_today, size: 18),
                            ),
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: DateTime(2005),
                                firstDate: DateTime(1950),
                                lastDate: DateTime.now(),
                              );
                              if (picked != null) {
                                _birthDateCtrl.text =
                                    '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          _input(_addressCtrl, 'Alamat'),
                          _input(_cityCtrl, 'Kota'),
                          _input(_provinceCtrl, 'Provinsi'),
                          _input(_postalCodeCtrl, 'Kode Pos', type: TextInputType.number),
                        ]
                      : [
                          _tile('Nama', user.name),
                          _tile('Nama Lengkap', user.fullName),
                          _tile('Email', user.email),
                          _tile('Nomor HP', user.phone),
                          _tile('Jenis Kelamin', user.gender),
                          _tile('Tanggal Lahir', user.birthDate),
                          _tile('Alamat', user.address),
                          _tile('Kota', user.city),
                          _tile('Provinsi', user.province),
                          _tile('Kode Pos', user.postalCode),
                        ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: _isEditing
                  ? ElevatedButton(
                      onPressed: vm.isUpdating ? null : () => _save(vm),
                      child: Text(vm.isUpdating ? 'Menyimpan...' : 'Simpan'),
                    )
                  : OutlinedButton(
                      onPressed: () => _logout(vm),
                      child: const Text('Logout', style: TextStyle(color: AppColors.accent)),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _input(TextEditingController ctrl, String label,
      {bool required = false, TextInputType? type}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        keyboardType: type,
        decoration: InputDecoration(labelText: label),
        validator: required ? (v) => (v == null || v.isEmpty) ? 'Wajib diisi' : null : null,
      ),
    );
  }

  Widget _tile(String title, String val) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      subtitle: Text(val.isNotEmpty ? val : '-', style: const TextStyle(fontSize: 15)),
    );
  }
}