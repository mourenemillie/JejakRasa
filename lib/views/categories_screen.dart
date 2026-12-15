import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category_model.dart';
import '../theme.dart';
import '../viewmodels/categories_viewmodel.dart';
import 'category_products_screen.dart';
import 'widgets/catalog_state_views.dart';
import 'widgets/product_image.dart';

/// Layar List Kategori (`GET /categories`).
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CategoriesViewModel>().load();
    });
  }

  void _openCategoryProducts(CategoryModel category) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryProductsPage(
          categoryId: category.id,
          initialCategory: category,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CategoriesViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kategori Menu'),
        actions: [
          IconButton(
            tooltip: 'Cari menu',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => Navigator.pushNamed(context, '/search'),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: vm.load,
        child: Builder(
          builder: (context) {
            if (vm.isLoading && vm.categories.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (vm.errorMessage != null && vm.categories.isEmpty) {
              return CatalogStateView(
                icon: Icons.cloud_off_rounded,
                title: 'Kategori gagal dimuat',
                subtitle: vm.errorMessage!,
                actionLabel: 'Coba Lagi',
                onAction: vm.load,
              );
            }
            if (vm.categories.isEmpty) {
              return const CatalogStateView(
                icon: Icons.grid_view_rounded,
                badgeColor: AppColors.pastelLilac,
                title: 'Belum ada kategori',
                subtitle: 'Kategori menu akan tampil di sini setelah tersedia.',
              );
            }

            return GridView.builder(
              padding: const EdgeInsets.all(20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 0.92,
              ),
              itemCount: vm.categories.length,
              itemBuilder: (context, index) {
                final cat = vm.categories[index];
                final tint = pastelColorFor(index);

                return Material(
                  color: tint.withValues(alpha: 0.55),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: InkWell(
                    onTap: () => _openCategoryProducts(cat),
                    borderRadius: BorderRadius.circular(22),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: PastelNetworkImage(
                              imageUrl: cat.imageUrl,
                              isRenderable: cat.hasRenderableImage,
                              colorSeed: index,
                              fallbackIcon: categoryIconFor(
                                '${cat.name} ${cat.slug}',
                              ),
                              iconSize: 28,
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            cat.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (cat.description != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              cat.description!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.textPrimary),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
