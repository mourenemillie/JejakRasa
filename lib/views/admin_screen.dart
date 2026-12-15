import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../viewmodels/admin_viewmodel.dart';
import '../viewmodels/profile_viewmodel.dart';
import 'profile_screen.dart';
import 'widgets/product_image.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminViewModel>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminViewModel>();
    final soldOut = vm.products.where((p) => p.stock <= 0).length;
    final inactive = vm.products.where((p) => !p.isActive).length;

    return Scaffold(
      appBar: _selectedIndex == 3
          ? null
          : AppBar(
              title: Text('Admin ${AppConfig.appName}'),
              toolbarHeight: 56,
              actions: [
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: vm.isLoading ? null : vm.load,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          RefreshIndicator(
            onRefresh: vm.load,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (vm.isLoading) const LinearProgressIndicator(),
                if (vm.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      vm.errorMessage!,
                      style: const TextStyle(color: AppColors.accent),
                    ),
                  ),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.5,
                  children: [
                    _SummaryCard('Produk', vm.products.length, Icons.cake),
                    _SummaryCard(
                      'Kategori',
                      vm.categories.length,
                      Icons.category,
                    ),
                    _SummaryCard('Stok 0', soldOut, Icons.inventory_2),
                    _SummaryCard('Nonaktif', inactive, Icons.visibility_off),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Produk Terbaru',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                ...vm.products
                    .take(5)
                    .map(
                      (p) => Card(
                        child: ListTile(
                          leading: SizedBox(
                            width: 48,
                            height: 48,
                            child: PastelNetworkImage(
                              imageUrl: p.imageUrl,
                              isRenderable: p.hasRenderableImage,
                              colorSeed: p.id,
                              iconSize: 22,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          title: Text(p.name),
                          subtitle: Text(
                            '${p.formattedPrice}${p.category != null ? ' • ${p.category!.name}' : ''}',
                          ),
                          trailing: Text(
                            'Stok ${p.stock}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
          _ProductAdminTab(vm: vm),
          _CategoryAdminTab(vm: vm),
          ChangeNotifierProvider(
            create: (_) => ProfileViewModel(),
            child: const ProfileScreen(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2_rounded),
            label: 'Produk',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            selectedIcon: Icon(Icons.category_rounded),
            label: 'Kategori',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  const _SummaryCard(this.label, this.value, this.icon);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(height: 6),
            Text(
              '$value',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(color: AppColors.primary),
            ),
            Text(label),
          ],
        ),
      ),
    );
  }
}

class _ProductAdminTab extends StatelessWidget {
  final AdminViewModel vm;
  const _ProductAdminTab({required this.vm});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: vm.categories.isEmpty
            ? null
            : () => _openProductForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Produk'),
      ),
      body: vm.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: vm.load,
              child: vm.products.isEmpty
                  ? ListView(
                      children: [
                        SizedBox(height: 120),
                        Center(child: Text('Belum ada produk')),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                      itemCount: vm.products.length,
                      itemBuilder: (_, index) {
                        final p = vm.products[index];
                        return Card(
                          child: ListTile(
                            leading: SizedBox(
                              width: 48,
                              height: 48,
                              child: PastelNetworkImage(
                                imageUrl: p.imageUrl,
                                isRenderable: p.hasRenderableImage,
                                colorSeed: p.id,
                                iconSize: 22,
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            title: Text(p.name),
                            subtitle: Text(
                              '${p.formattedPrice} • Stok ${p.stock} • ${p.isActive ? 'Aktif' : 'Nonaktif'}${p.description != null ? '\n${p.description}' : ''}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            isThreeLine: p.description != null,
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) async {
                                if (value == 'edit') {
                                  await _openProductForm(context, product: p);
                                } else {
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      title: const Text('Hapus produk?'),
                                      content: Text(
                                        'Produk "${p.name}" akan dihapus.',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, false),
                                          child: const Text('Batal'),
                                        ),
                                        ElevatedButton(
                                          onPressed: () =>
                                              Navigator.pop(context, true),
                                          child: const Text('Hapus'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (ok == true) {
                                    final deleted = await vm.deleteProduct(p.id);
                                    if (!deleted && context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            vm.errorMessage ??
                                                'Gagal menghapus produk.',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Hapus'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }

  Future<void> _openProductForm(
    BuildContext context, {
    ProductModel? product,
  }) async {
    final initialCatId = product?.category?.id;
    final hasInitialCat =
        initialCatId != null &&
        vm.categories.any((c) => c.id == initialCatId);
    final categoryId = ValueNotifier<int?>(
      hasInitialCat
          ? initialCatId
          : (vm.categories.isNotEmpty ? vm.categories.first.id : null),
    );
    final name = TextEditingController(text: product?.name ?? '');
    final sku = TextEditingController(
      text: product?.sku ?? AppConfig.skuPrefix,
    );
    final price = TextEditingController(text: product?.price.toString() ?? '');
    final stock = TextEditingController(text: product?.stock.toString() ?? '0');
    final weight = TextEditingController(
      text: product?.weight?.toString() ?? '',
    );
    final description = TextEditingController(text: product?.description ?? '');
    final active = ValueNotifier<bool>(product?.isActive ?? true);
    final imageBytes = ValueNotifier<Uint8List?>(null);
    final imageName = ValueNotifier<String?>(null);
    final isSaving = ValueNotifier<bool>(false);
    final localError = ValueNotifier<String?>(null);

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => ValueListenableBuilder<bool>(
        valueListenable: isSaving,
        builder: (_, saving, _) => AlertDialog(
          title: Text(product == null ? 'Tambah Produk' : 'Edit Produk'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Nama'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: sku,
                  decoration: const InputDecoration(
                    labelText: 'SKU (diawali RTE-)',
                  ),
                ),
                const SizedBox(height: 10),
                ValueListenableBuilder<int?>(
                  valueListenable: categoryId,
                  builder: (_, value, _) => DropdownButtonFormField<int>(
                    initialValue: value,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: vm.categories
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        )
                        .toList(),
                    onChanged: saving ? null : (v) => categoryId.value = v,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Harga'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: stock,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Stok'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: weight,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Berat (gram)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: description,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Deskripsi'),
                ),
                const SizedBox(height: 10),
                ValueListenableBuilder<Uint8List?>(
                  valueListenable: imageBytes,
                  builder: (_, bytes, _) => OutlinedButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            final file = await ImagePicker().pickImage(
                              source: ImageSource.gallery,
                              imageQuality: 85,
                            );
                            if (file == null) return;
                            final pickedBytes = await file.readAsBytes();
                            if (pickedBytes.length >
                                ApiService.maxAvatarBytes) {
                              localError.value =
                                  'Ukuran foto maksimal 2 MB.';
                              return;
                            }
                            localError.value = null;
                            imageBytes.value = pickedBytes;
                            imageName.value = file.name;
                          },
                    icon: const Icon(Icons.image_outlined),
                    label: Text(
                      bytes == null
                          ? 'Pilih gambar'
                          : (imageName.value ?? 'Gambar dipilih'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: active,
                  builder: (_, value, _) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Produk aktif'),
                    value: value,
                    onChanged: saving ? null : (v) => active.value = v,
                  ),
                ),
                ValueListenableBuilder<String?>(
                  valueListenable: localError,
                  builder: (_, err, _) => err == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            err,
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving
                  ? null
                  : () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final finalSku = sku.text.trim().toUpperCase();
                      final parsedPrice = double.tryParse(price.text.trim());
                      final parsedStock = int.tryParse(stock.text.trim());
                      if (!finalSku.startsWith(AppConfig.skuPrefix) ||
                          finalSku.length <= AppConfig.skuPrefix.length ||
                          categoryId.value == null ||
                          name.text.trim().isEmpty ||
                          parsedPrice == null ||
                          parsedStock == null) {
                        localError.value =
                            'Periksa nama, SKU (contoh RTE-CAKE-002), kategori, harga, dan stok.';
                        return;
                      }

                      localError.value = null;
                      isSaving.value = true;
                      final ok = await vm.saveProduct(
                        id: product?.id,
                        categoryId: categoryId.value!,
                        name: name.text.trim(),
                        sku: finalSku,
                        price: parsedPrice,
                        stock: parsedStock,
                        weight: double.tryParse(weight.text.trim()),
                        description: description.text.trim(),
                        isActive: active.value,
                        imageBytes: imageBytes.value?.toList(),
                        imageFilename: imageName.value,
                      );
                      isSaving.value = false;
                      if (!dialogContext.mounted) return;
                      if (ok) {
                        Navigator.pop(dialogContext, true);
                      } else {
                        localError.value =
                            vm.errorMessage ?? 'Gagal menyimpan produk.';
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            product == null
                ? 'Produk berhasil ditambahkan.'
                : 'Produk berhasil diperbarui.',
          ),
        ),
      );
    }
  }
}

class _CategoryAdminTab extends StatelessWidget {
  final AdminViewModel vm;
  const _CategoryAdminTab({required this.vm});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCategoryForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kategori'),
      ),
      body: vm.categories.isEmpty
          ? const Center(child: Text('Belum ada kategori'))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              itemCount: vm.categories.length,
              itemBuilder: (_, index) {
                final c = vm.categories[index];
                return Card(
                  child: ListTile(
                    title: Text(c.name),
                    subtitle: Text(
                      '${c.isActive ? 'Aktif' : 'Nonaktif'}${c.description != null ? ' • ${c.description}' : ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) async {
                        if (value == 'edit') {
                          await _openCategoryForm(context, category: c);
                        } else {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('Hapus kategori?'),
                              content: Text(
                                'Kategori "${c.name}" akan dihapus.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Batal'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Hapus'),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) {
                            final deleted = await vm.deleteCategory(c.id);
                            if (!deleted && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    vm.errorMessage ??
                                        'Gagal menghapus kategori.',
                                  ),
                                ),
                              );
                            }
                          }
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'delete', child: Text('Hapus')),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _openCategoryForm(
    BuildContext context, {
    CategoryModel? category,
  }) async {
    final name = TextEditingController(text: category?.name ?? '');
    final slug = TextEditingController(
      text: category?.slug ?? AppConfig.categoryPrefix,
    );
    final description = TextEditingController(
      text: category?.description ?? '',
    );
    final active = ValueNotifier<bool>(category?.isActive ?? true);
    final isSaving = ValueNotifier<bool>(false);
    final localError = ValueNotifier<String?>(null);

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => ValueListenableBuilder<bool>(
        valueListenable: isSaving,
        builder: (_, saving, _) => AlertDialog(
          title: Text(category == null ? 'Tambah Kategori' : 'Edit Kategori'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Nama'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: slug,
                  decoration: const InputDecoration(
                    labelText: 'Slug (diawali rte-)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: description,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Deskripsi'),
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: active,
                  builder: (_, value, _) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Kategori aktif'),
                    value: value,
                    onChanged: saving ? null : (v) => active.value = v,
                  ),
                ),
                ValueListenableBuilder<String?>(
                  valueListenable: localError,
                  builder: (_, err, _) => err == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            err,
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving
                  ? null
                  : () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final finalSlug = slug.text.trim().toLowerCase();
                      if (name.text.trim().isEmpty ||
                          !finalSlug.startsWith(AppConfig.categoryPrefix) ||
                          finalSlug.length <=
                              AppConfig.categoryPrefix.length) {
                        localError.value =
                            'Nama wajib diisi dan slug diawali rte- (contoh rte-cakes).';
                        return;
                      }
                      localError.value = null;
                      isSaving.value = true;
                      final ok = await vm.saveCategory(
                        id: category?.id,
                        name: name.text.trim(),
                        slug: finalSlug,
                        description: description.text.trim(),
                        isActive: active.value,
                      );
                      isSaving.value = false;
                      if (!dialogContext.mounted) return;
                      if (ok) {
                        Navigator.pop(dialogContext, true);
                      } else {
                        localError.value =
                            vm.errorMessage ?? 'Gagal menyimpan kategori.';
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            category == null
                ? 'Kategori berhasil ditambahkan.'
                : 'Kategori berhasil diperbarui.',
          ),
        ),
      );
    }
  }
}
