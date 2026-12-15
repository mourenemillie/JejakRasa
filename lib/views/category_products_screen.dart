import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category_model.dart';
import '../theme.dart';
import '../viewmodels/categories_viewmodel.dart';
import 'product_detail_screen.dart';
import 'widgets/catalog_state_views.dart';
import 'widgets/product_card.dart';
import 'widgets/product_image.dart';

/// Pembungkus Provider untuk membuka daftar produk per kategori (`GET /products/category/{id}`).
class CategoryProductsPage extends StatelessWidget {
  final int categoryId;
  final CategoryModel? initialCategory;

  const CategoryProductsPage({
    super.key,
    required this.categoryId,
    this.initialCategory,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CategoryProductsViewModel(
        categoryId: categoryId,
        initialCategory: initialCategory,
      ),
      child: const CategoryProductsScreen(),
    );
  }
}

class CategoryProductsScreen extends StatefulWidget {
  const CategoryProductsScreen({super.key});

  @override
  State<CategoryProductsScreen> createState() => _CategoryProductsScreenState();
}

class _CategoryProductsScreenState extends State<CategoryProductsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CategoryProductsViewModel>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CategoryProductsViewModel>();
    final category = vm.category;

    return Scaffold(
      appBar: AppBar(title: Text(category?.name ?? 'Daftar Produk')),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: vm.load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (category != null)
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: pastelColorFor(category.id).withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          categoryIconFor('${category.name} ${category.slug}'),
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (category.description != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                category.description!,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppColors.textPrimary),
                              ),
                            ],
                            if (category.productsCount != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                '${category.productsCount} menu tersedia',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (vm.isLoading && vm.products.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (vm.errorMessage != null && vm.products.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: CatalogStateView(
                  icon: Icons.cloud_off_rounded,
                  title: 'Produk gagal dimuat',
                  subtitle: vm.errorMessage!,
                  actionLabel: 'Coba Lagi',
                  onAction: vm.load,
                ),
              )
            else if (vm.products.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: CatalogStateView(
                  icon: Icons.bakery_dining_outlined,
                  badgeColor: AppColors.pastelPeach,
                  title: 'Kategori ini masih kosong',
                  subtitle: 'Belum ada produk di kategori ini.',
                ),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.74,
                  ),
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final item = vm.products[index];
                    return ProductCard(
                      product: item,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductDetailPage(
                            productId: item.id,
                            initialProduct: item,
                          ),
                        ),
                      ),
                    );
                  }, childCount: vm.products.length),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  child: vm.hasMore
                      ? OutlinedButton(
                          onPressed: vm.isLoadingMore ? null : vm.loadMore,
                          child: vm.isLoadingMore
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Muat Lebih Banyak'),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
