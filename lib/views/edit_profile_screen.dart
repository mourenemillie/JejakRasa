import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/edit_profile_viewmodel.dart';
import 'widgets/editable_avatar.dart';
import '../services/api_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameC;
  late final TextEditingController _phoneC;
  late final TextEditingController _fullNameC;
  late final TextEditingController _birthC;
  late final TextEditingController _addressC;
  late final TextEditingController _cityC;
  late final TextEditingController _provinceC;
  late final TextEditingController _postalC;

  @override
  void initState() {
    super.initState();
    // Isi form dengan data user yang sekarang
    final u = context.read<EditProfileViewModel>().user;
    _nameC = TextEditingController(text: u.name);
    _phoneC = TextEditingController(text: u.phone ?? '');
    _fullNameC = TextEditingController(text: u.fullName ?? '');
    _birthC = TextEditingController(text: (u.birthDate ?? '').split('T').first);
    _addressC = TextEditingController(text: u.address ?? '');
    _cityC = TextEditingController(text: u.city ?? '');
    _provinceC = TextEditingController(text: u.province ?? '');
    _postalC = TextEditingController(text: u.postalCode ?? '');
  }

  @override
  void dispose() {
    _nameC.dispose();
    _phoneC.dispose();
    _fullNameC.dispose();
    _birthC.dispose();
    _addressC.dispose();
    _cityC.dispose();
    _provinceC.dispose();
    _postalC.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final now = DateTime.now();
    var initial = DateTime.tryParse(_birthC.text) ?? DateTime(2000);
    if (initial.isAfter(now)) initial = now;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _birthC.text = _fmt(picked));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final vm = context.read<EditProfileViewModel>();

    final ok = await vm.save(
      name: _nameC.text,
      phone: _phoneC.text,
      fullName: _fullNameC.text,
      birthDate: _birthC.text,
      address: _addressC.text,
      city: _cityC.text,
      province: _provinceC.text,
      postalCode: _postalC.text,
    );
    if (!mounted) return;

    if (ok) {
      Navigator.pop(context, true); // kembali ke profil, tandai berhasil
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.errorMessage ?? 'Gagal menyimpan profil')),
      );
    }
  }

  InputDecoration _dec(String label, IconData icon) =>
      InputDecoration(labelText: label, prefixIcon: Icon(icon));

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EditProfileViewModel>();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Edit Profil'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                EditableAvatar(
                  avatarUrl: vm.user.avatar,
                  isLoading: vm.isLoading,
                  onUpload: vm.uploadAvatar,
                  onDelete: vm.deleteAvatar,
                  getErrorMessage: () => vm.errorMessage,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _nameC,
                  decoration: _dec('Nama', Icons.person_outline),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama wajib diisi'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phoneC,
                  keyboardType: TextInputType.phone,
                  decoration: _dec('No. HP', Icons.phone_outlined),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'No. HP wajib diisi'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _fullNameC,
                  decoration: _dec('Nama lengkap', Icons.badge_outlined),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: vm.gender,
                  decoration: _dec('Jenis kelamin', Icons.wc_outlined),
                  items: const [
                    DropdownMenuItem(value: 'male', child: Text('Laki-laki')),
                    DropdownMenuItem(value: 'female', child: Text('Perempuan')),
                  ],
                  onChanged: vm.setGender,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _birthC,
                  readOnly: true,
                  onTap: _pickDate,
                  decoration: _dec(
                    'Tanggal lahir',
                    Icons.calendar_today_outlined,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _addressC,
                  maxLines: 2,
                  decoration: _dec('Alamat', Icons.home_outlined),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _cityC,
                  decoration: _dec('Kota', Icons.location_city_outlined),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _provinceC,
                  decoration: _dec('Provinsi', Icons.map_outlined),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _postalC,
                  keyboardType: TextInputType.number,
                  decoration: _dec(
                    'Kode pos',
                    Icons.markunread_mailbox_outlined,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: vm.isLoading ? null : _save,
                    child: vm.isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Kembali'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
