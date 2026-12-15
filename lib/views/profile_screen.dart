import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme.dart';
import '../viewmodels/cart_viewmodel.dart';
import '../viewmodels/edit_profile_viewmodel.dart';
import '../viewmodels/profile_viewmodel.dart';
import 'edit_profile_screen.dart';
import 'widgets/editable_avatar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    // Panggil setelah frame pertama supaya aman memakai context.read
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProfileViewModel>().load();
    });
  }

  Future<void> _openEdit() async {
    final user = context.read<ProfileViewModel>().user;
    if (user == null) return;

    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => EditProfileViewModel(user),
          child: const EditProfileScreen(),
        ),
      ),
    );

    if (changed == true && mounted) {
      await context.read<ProfileViewModel>().load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui')),
      );
    } else if (mounted) {
      await context.read<ProfileViewModel>().syncFromLocal();
    }
  }

  Future<void> _confirmLogout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Yakin ingin keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;

    await context.read<ProfileViewModel>().logout();
    if (!mounted) return;
    context.read<CartViewModel>().clearLocal();
    Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final user = vm.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: vm.isLoading ? null : vm.refresh,
          ),
        ],
      ),
      body: user == null
          ? Center(
              child: vm.isLoading
                  ? const CircularProgressIndicator()
                  : Text(vm.errorMessage ?? 'Data tidak tersedia'),
            )
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (vm.isLoading) const LinearProgressIndicator(),
                const SizedBox(height: 16),
                Center(
                  child: EditableAvatar(
                    avatarUrl: user.avatar,
                    isLoading: vm.isLoading,
                    onUpload: vm.uploadAvatar,
                    onDelete: vm.deleteAvatar,
                    getErrorMessage: () => vm.errorMessage,
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    user.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 24),
                _InfoTile(Icons.email_outlined, 'Email', user.email),
                _InfoTile(Icons.phone_outlined, 'No. HP', user.phone),
                _InfoTile(Icons.badge_outlined, 'Nama lengkap', user.fullName),
                _InfoTile(
                  Icons.wc_outlined,
                  'Jenis kelamin',
                  _genderLabel(user.gender),
                ),
                _InfoTile(
                  Icons.cake_outlined,
                  'Tanggal lahir',
                  user.birthDate?.split('T').first,
                ),
                _InfoTile(Icons.home_outlined, 'Alamat', user.address),
                _InfoTile(Icons.location_city_outlined, 'Kota', user.city),
                _InfoTile(Icons.map_outlined, 'Provinsi', user.province),
                _InfoTile(
                  Icons.markunread_mailbox_outlined,
                  'Kode pos',
                  user.postalCode,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _openEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Profil'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    side: const BorderSide(color: AppColors.accent),
                  ),
                  onPressed: _confirmLogout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar'),
                ),
              ],
            ),
    );
  }

  String? _genderLabel(String? g) {
    if (g == 'male') return 'Laki-laki';
    if (g == 'female') return 'Perempuan';
    return g;
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  const _InfoTile(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label, style: Theme.of(context).textTheme.bodySmall),
      subtitle: Text(
        (value == null || value!.isEmpty) ? '-' : value!,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}
