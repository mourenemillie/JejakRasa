import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product_model.dart';
import '../theme.dart';
import '../viewmodels/cart_viewmodel.dart';
import '../viewmodels/product_detail_viewmodel.dart';
import 'widgets/catalog_state_views.dart';
import 'widgets/product_image.dart';

/// Pembungkus Provider untuk Detail Produk (`GET /products/{id}`).
class ProductDetailPage extends StatelessWidget {
  final int productId;
  final ProductModel? initialProduct;

  const ProductDetailPage({
    super.key,
    required this.productId,
    this.initialProduct,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ProductDetailViewModel(
        productId: productId,
        initialProduct: initialProduct,
      ),
      child: const ProductDetailScreen(),
    );
  }
}

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  double _buttonScale = 1.0;
  bool _isAdding = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductDetailViewModel>().load();
    });
  }

  Future<void> _onAddToCart(ProductModel product, int qty) async {
    if (_isAdding) return; // <-- TAMBAHAN BARU

    setState(() {
      _buttonScale = 0.94;
      _isAdding = true; // <-- TAMBAHAN BARU
    });
    await Future<void>.delayed(const Duration(milliseconds: 110));
    if (!mounted) return;
    setState(() => _buttonScale = 1.0);

   final cart = context.read<CartViewModel>(); // <-- DIUBAH
    final added = await cart.addProduct(product, qty); // <-- DIUBAH (ditambah await)
    if (!mounted) return; // <-- TAMBAHAN BARU

    setState(() => _isAdding = false); // <-- TAMBAHAN BARU

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added
              ? '$qty x ${product.name} ditambahkan ke keranjang.'
              : (cart.errorMessage ?? 'Jumlah melebihi stok yang tersedia.'), // <-- DIUBAH
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProductDetailViewModel>();
    final product = vm.product;

    if (product == null && vm.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Menu')),
        body: CatalogStateView(
          icon: Icons.cloud_off_rounded,
          title: 'Detail menu gagal dimuat',
          subtitle: vm.errorMessage ?? 'Produk tidak ditemukan.',
          actionLabel: 'Coba Lagi',
          onAction: vm.load,
        ),
      );
    }

    final available = product.isAvailable;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: AppColors.background,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: AppColors.cream.withValues(alpha: 0.9),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.textPrimary,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Padding(
                padding: const EdgeInsets.fromLTRB(16, 48, 16, 12),
                child: PastelNetworkImage(
                  imageUrl: product.imageUrl,
                  isRenderable: product.hasRenderableImage,
                  colorSeed: product.id,
                  fallbackIcon: categoryIconFor(
                    product.category?.name ?? product.name,
                  ),
                  iconSize: 72,
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (vm.isLoading) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: 12),
                  ],
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (product.category != null)
                        _InfoPill(
                          label: product.category!.name,
                          bgColor: pastelColorFor(product.category!.id),
                        ),
                      _InfoPill(
                        label: available
                            ? 'Stok ${product.stock}'
                            : 'Stok Habis',
                        bgColor: available
                            ? AppColors.pastelMint
                            : AppColors.pastelPink,
                        textColor: available
                            ? AppColors.textPrimary
                            : AppColors.accent,
                      ),
                      if (product.formattedWeight != null)
                        _InfoPill(
                          label: product.formattedWeight!,
                          bgColor: AppColors.pastelLilac,
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    product.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    product.formattedPrice,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tentang Menu Ini',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          product.description ?? 'Menu spesial dengan cita rasa lembut, dibuat untuk menemani harimu.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  if (vm.pairingSuggestions.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text(
                      'Cocok Dipadukan Dengan',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 132,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: vm.pairingSuggestions.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final pair = vm.pairingSuggestions[index];
                          return SizedBox(
                            width: 190,
                            child: Material(
                              color: AppColors.card,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                                side: const BorderSide(color: AppColors.border),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ProductDetailPage(
                                      productId: pair.id,
                                      initialProduct: pair,
                                    ),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 64,
                                        height: 92,
                                        child: PastelNetworkImage(
                                          imageUrl: pair.imageUrl,
                                          isRenderable: pair.hasRenderableImage,
                                          colorSeed: pair.id,
                                          fallbackIcon: categoryIconFor(
                                            pair.name,
                                          ),
                                          iconSize: 28,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              pair.name,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              pair.formattedPrice,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          decoration: const BoxDecoration(
            color: AppColors.card,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: available && vm.quantity > 1
                          ? vm.decrementQty
                          : null,
                      icon: const Icon(Icons.remove_rounded, size: 18),
                    ),
                    Text(
                      '${vm.quantity}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    IconButton(
                      onPressed: available && vm.quantity < product.stock
                          ? vm.incrementQty
                          : null,
                      icon: const Icon(Icons.add_rounded, size: 18),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AnimatedScale(
                  scale: _buttonScale,
                  duration: const Duration(milliseconds: 110),
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: (available && !_isAdding) // <-- DIUBAH
                          ? () => _onAddToCart(product, vm.quantity)
                          : null,
                      icon: _isAdding // <-- DIUBAH
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.shopping_bag_outlined, size: 19),
                      label: Text(
                        !available // <-- DIUBAH
                            ? 'Stok Habis'
                            : (_isAdding
                                ? 'Menambahkan...'
                                : 'Tambah ke Keranjang'),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _InfoPill({
    required this.label,
    required this.bgColor,
    this.textColor = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
