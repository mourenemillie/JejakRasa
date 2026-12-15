import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../theme.dart';
import 'network_image_view.dart';

/// Avatar profil yang bisa ditekan untuk menambah, mengganti, atau menghapus foto.
class EditableAvatar extends StatelessWidget {
  final String? avatarUrl;
  final bool isLoading;
  final Future<bool> Function(List<int> bytes, String filename) onUpload;
  final Future<bool> Function() onDelete;
  final String? Function() getErrorMessage;
  final double radius;

  const EditableAvatar({
    super.key,
    required this.avatarUrl,
    required this.isLoading,
    required this.onUpload,
    required this.onDelete,
    required this.getErrorMessage,
    this.radius = 48,
  });

  bool get _hasAvatar => avatarUrl != null && avatarUrl!.startsWith('http');

  Future<void> _pickAndUpload(BuildContext context, ImageSource source) async {
    XFile? file;
    try {
      final picker = ImagePicker();
      file = await picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 800,
      );
    } on MissingPluginException {
      if (!context.mounted) return;
      _showSnack(
        context,
        'Plugin foto belum aktif. Hentikan lalu jalankan ulang aplikasi (rebuild).',
      );
      return;
    } on UnimplementedError {
      if (!context.mounted) return;
      _showSnack(
        context,
        'Kamera tidak didukung di perangkat ini, silakan pilih dari Galeri.',
      );
      return;
    } on PlatformException catch (e) {
      if (!context.mounted) return;
      _showSnack(
        context,
        e.message?.isNotEmpty == true
            ? e.message!
            : 'Tidak dapat mengakses ${source == ImageSource.camera ? 'kamera' : 'galeri'}.',
      );
      return;
    } catch (e) {
      if (!context.mounted) return;
      _showSnack(
        context,
        'Gagal membuka ${source == ImageSource.camera ? 'kamera' : 'galeri'}: $e',
      );
      return;
    }

    if (file == null) return;

    final bytes = await file.readAsBytes();
    final ok = await onUpload(bytes, file.name);
    if (!context.mounted) return;
    _showSnack(
      context,
      ok
          ? 'Foto profil berhasil diperbarui'
          : (getErrorMessage() ?? 'Gagal mengunggah foto profil'),
    );
  }

  Future<void> _removeAvatar(BuildContext context) async {
    final ok = await onDelete();
    if (!context.mounted) return;
    _showSnack(
      context,
      ok
          ? 'Foto profil berhasil dihapus'
          : (getErrorMessage() ?? 'Gagal menghapus foto profil'),
    );
  }

  void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showOptions(BuildContext context) async {
    if (isLoading) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil dari Kamera'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            if (_hasAvatar)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.accent,
                ),
                title: const Text(
                  'Hapus Foto',
                  style: TextStyle(color: AppColors.accent),
                ),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
          ],
        ),
      ),
    );
    if (!context.mounted || action == null) return;
    if (action == 'gallery') {
      await _pickAndUpload(context, ImageSource.gallery);
    } else if (action == 'camera') {
      await _pickAndUpload(context, ImageSource.camera);
    } else if (action == 'delete') {
      await _removeAvatar(context);
    }
  }

  Widget _defaultIcon() {
    return Icon(Icons.person, size: radius, color: AppColors.textSecondary);
  }

  @override
  Widget build(BuildContext context) {
    final diameter = radius * 2;
    return GestureDetector(
      onTap: isLoading ? null : () => _showOptions(context),
      child: SizedBox(
        width: diameter,
        height: diameter,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: diameter,
              height: diameter,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.card,
                border: Border.all(color: AppColors.border, width: 1.5),
              ),
              child: ClipOval(
                child: _hasAvatar
                    ? NetworkImageView(
                        imageUrl: avatarUrl!,
                        fit: BoxFit.cover,
                        borderRadius: BorderRadius.circular(radius),
                        placeholderBuilder: () => const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        fallbackBuilder: () => Center(child: _defaultIcon()),
                      )
                    : Center(child: _defaultIcon()),
              ),
            ),
            if (isLoading)
              Container(
                width: diameter,
                height: diameter,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black38,
                ),
                child: const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.background, width: 2),
                ),
                child: Icon(
                  _hasAvatar ? Icons.edit : Icons.camera_alt,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
