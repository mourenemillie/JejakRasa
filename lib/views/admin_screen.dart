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
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _AdminHomeTab(
            vm: vm,
            onAddProduct: () => _openProductForm(context, vm),
            onEditProduct: (p) => _openProductForm(context, vm, product: p),
            onGoProducts: () => setState(() => _selectedIndex = 1),
          ),
          _ProductAdminTab(vm: vm, onAdd: () => _openProductForm(context, vm)),
          _CategoryAdminTab(vm: vm),
          ChangeNotifierProvider(
            create: (_) => ProfileViewModel(),
            child: const ProfileScreen(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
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

class _AdminHomeTab extends StatelessWidget {
  final AdminViewModel vm;
  final VoidCallback onAddProduct;
  final ValueChanged<ProductModel> onEditProduct;
  final VoidCallback onGoProducts;
  const _AdminHomeTab({
    required this.vm,
    required this.onAddProduct,
    required this.onEditProduct,
    required this.onGoProducts,
  });

  @override
  Widget build(BuildContext context) {
    final products = vm.products;
    final habis = products.where((p) => p.stock <= 0).length;
    final nonaktif = products.where((p) => !p.isActive).length;
    final menipis = products.where((p) => p.stock > 0 && p.stock <= 10).toList()
      ..sort((a, b) => a.stock.compareTo(b.stock));
    final name = (vm.adminName != null && vm.adminName!.trim().isNotEmpty)
        ? vm.adminName!.trim()
        : 'Admin Rootie';

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: vm.categories.isEmpty ? null : onAddProduct,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Tambah Produk',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: vm.load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _Header(
                name: name,
                onRefresh: vm.isLoading ? null : vm.load,
              ),
            ),
            if (vm.isLoading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: LinearProgressIndicator(),
                ),
              ),
            if (vm.errorMessage != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Text(
                    vm.errorMessage!,
                    style: const TextStyle(color: AppColors.accent),
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 112,
                ),
                delegate: SliverChildListDelegate([
                  _StatCard(
                    imageAsset: 'assets/logo rootie.png',
                    icon: Icons.cake_rounded,
                    value: products.length,
                    label: 'Produk',
                    chipColor: AppColors.pastelPink,
                    accent: AppColors.primary,
                  ),
                  _StatCard(
                    icon: Icons.category_rounded,
                    value: vm.categories.length,
                    label: 'Kategori',
                    chipColor: AppColors.pastelPeach,
                    accent: const Color(0xFF7C8A56),
                  ),
                  _StatCard(
                    icon: Icons.inventory_2_rounded,
                    value: habis,
                    label: 'Stok Habis',
                    chipColor: const Color(0xFFFFE4CC),
                    accent: habis > 0
                        ? AppColors.accent
                        : AppColors.textSecondary,
                    warn: habis > 0,
                  ),
                  _StatCard(
                    icon: Icons.visibility_off_rounded,
                    value: nonaktif,
                    label: 'Nonaktif',
                    chipColor: const Color(0xFFEDE8E5),
                    accent: nonaktif > 0
                        ? const Color(0xFFE6A23C)
                        : AppColors.textSecondary,
                    warn: nonaktif > 0,
                  ),
                ]),
              ),
            ),
            SliverToBoxAdapter(child: _OrdersCard(onSeeAll: onGoProducts)),
            if (menipis.isNotEmpty) ...[
              const SliverToBoxAdapter(
                child: _SectionTitle(
                  title: 'Stok Menipis',
                  icon: Icons.warning_amber_rounded,
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.separated(
                  itemCount: menipis.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) =>
                      _ProductTile(product: menipis[i], onEdit: onEditProduct),
                ),
              ),
            ],
            const SliverToBoxAdapter(
              child: _SectionTitle(title: 'Produk Terbaru'),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: products.isEmpty
                  ? const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(child: Text('Belum ada produk')),
                      ),
                    )
                  : SliverList.separated(
                      itemCount: products.length > 8 ? 8 : products.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => _ProductTile(
                        product: products[i],
                        onEdit: onEditProduct,
                      ),
                    ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String name;
  final Future<void> Function()? onRefresh;
  const _Header({required this.name, this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(20, top + 16, 12, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFD0DA), AppColors.background],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, $name 👋',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Pantau toko kamu hari ini',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: Colors.white.withValues(alpha: 0.8),
            shape: const CircleBorder(),
            child: IconButton(
              onPressed: onRefresh,
              icon: const Icon(
                Icons.refresh_rounded,
                color: AppColors.textPrimary,
              ),
              tooltip: 'Muat ulang',
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String? imageAsset;
  final int value;
  final String label;
  final Color chipColor;
  final Color accent;
  final bool warn;
  const _StatCard({
    required this.icon,
    this.imageAsset,
    required this.value,
    required this.label,
    required this.chipColor,
    required this.accent,
    this.warn = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: warn ? accent.withValues(alpha: 0.5) : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: chipColor, shape: BoxShape.circle),
            padding: imageAsset != null ? const EdgeInsets.all(8) : null,
            child: imageAsset != null
                ? Image.asset(
                    imageAsset!,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Icon(icon, color: accent, size: 22),
                  )
                : Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$value',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      height: 1.1,
                    ),
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrdersCard extends StatelessWidget {
  final VoidCallback onSeeAll;
  const _OrdersCard({required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Text(
                  'Pesanan Hari Ini',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: onSeeAll,
                  child: const Text(
                    'Lihat produk',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Row(
              children: [
                _OrderPill(
                  label: 'Baru',
                  count: 0,
                  color: AppColors.primary,
                  bg: Color(0xFFFFE1E7),
                ),
                SizedBox(width: 8),
                _OrderPill(
                  label: 'Diproses',
                  count: 0,
                  color: Color(0xFFE6A23C),
                  bg: Color(0xFFFFE4CC),
                ),
                SizedBox(width: 8),
                _OrderPill(
                  label: 'Selesai',
                  count: 0,
                  color: Color(0xFF5FA56B),
                  bg: Color(0xFFE3F1E5),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderPill extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final Color bg;
  const _OrderPill({
    required this.label,
    required this.count,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData? icon;
  const _SectionTitle({required this.title, this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: const Color(0xFFE6A23C)),
            const SizedBox(width: 6),
          ],
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  final ProductModel product;
  final ValueChanged<ProductModel> onEdit;
  const _ProductTile({required this.product, required this.onEdit});

  Color get _stockColor {
    if (product.stock <= 0) return AppColors.accent;
    if (product.stock <= 10) return const Color(0xFFE6A23C);
    return const Color(0xFF5FA56B);
  }

  String get _stockLabel =>
      product.stock <= 0 ? 'Habis' : 'Stok ${product.stock}';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 54,
            height: 54,
            child: PastelNetworkImage(
              imageUrl: product.imageUrl,
              isRenderable: product.hasRenderableImage,
              colorSeed: product.id,
              iconSize: 24,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (!product.isActive) ...[
                      const SizedBox(width: 6),
                      const _Badge(
                        text: 'Nonaktif',
                        color: AppColors.textSecondary,
                        bg: Color(0xFFEDE8E5),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${product.formattedPrice}${product.category != null ? ' • ${product.category!.name}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                _Badge(
                  text: _stockLabel,
                  color: _stockColor,
                  bg: _stockColor.withValues(alpha: 0.14),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => onEdit(product),
            icon: const Icon(
              Icons.edit_rounded,
              size: 20,
              color: AppColors.primary,
            ),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.pastelPink.withValues(alpha: 0.55),
            ),
            tooltip: 'Edit',
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  final Color bg;
  const _Badge({required this.text, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _ProductAdminTab extends StatelessWidget {
  final AdminViewModel vm;
  final VoidCallback onAdd;
  const _ProductAdminTab({required this.vm, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Produk ${AppConfig.appName}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: vm.categories.isEmpty ? null : onAdd,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Produk'),
      ),
      body: vm.isLoading && vm.products.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: vm.load,
              child: vm.products.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 120),
                        Center(child: Text('Belum ada produk')),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                      itemCount: vm.products.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final p = vm.products[index];
                        return _ProductTile(
                          product: p,
                          onEdit: (prod) =>
                              _openProductForm(context, vm, product: prod),
                        );
                      },
                    ),
            ),
    );
  }
}

class _CategoryAdminTab extends StatelessWidget {
  final AdminViewModel vm;
  const _CategoryAdminTab({required this.vm});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kategori')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCategoryForm(context, vm),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kategori'),
      ),
      body: RefreshIndicator(
        onRefresh: vm.load,
        child: vm.categories.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('Belum ada kategori')),
                ],
              )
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
                            await _openCategoryForm(context, vm, category: c);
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
                                    onPressed: () =>
                                        Navigator.pop(context, true),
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
      ),
    );
  }
}

Future<void> _openProductForm(
  BuildContext context,
  AdminViewModel vm, {
  ProductModel? product,
}) async {
  final initialCatId = product?.category?.id;
  final hasInitialCat =
      initialCatId != null && vm.categories.any((c) => c.id == initialCatId);
  final categoryId = ValueNotifier<int?>(
    hasInitialCat
        ? initialCatId
        : (vm.categories.isNotEmpty ? vm.categories.first.id : null),
  );
  final name = TextEditingController(text: product?.name ?? '');
  final sku = TextEditingController(text: product?.sku ?? AppConfig.skuPrefix);
  final price = TextEditingController(text: product?.price.toString() ?? '');
  final stock = TextEditingController(text: product?.stock.toString() ?? '0');
  final weight = TextEditingController(text: product?.weight?.toString() ?? '');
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
                        (c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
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
                          if (pickedBytes.length > ApiService.maxAvatarBytes) {
                            localError.value = 'Ukuran foto maksimal 2 MB.';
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
                      localError.value = 'Periksa nama, SKU (contoh RTE-CAKE-002), kategori, harga, dan stok.';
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

Future<void> _openCategoryForm(
  BuildContext context,
  AdminViewModel vm, {
  CategoryModel? category,
}) async {
  final name = TextEditingController(text: category?.name ?? '');
  final slug = TextEditingController(
    text: category?.slug ?? AppConfig.categoryPrefix,
  );
  final description = TextEditingController(text: category?.description ?? '');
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
                        finalSlug.length <= AppConfig.categoryPrefix.length) {
                      localError.value = 'Nama wajib diisi dan slug diawali rte- (contoh rte-cakes).';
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



