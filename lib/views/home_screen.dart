import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product_model.dart';
import '../theme.dart';
import '../viewmodels/cart_viewmodel.dart';
import '../viewmodels/home_viewmodel.dart';
import '../viewmodels/notification_viewmodel.dart';
import '../viewmodels/profile_viewmodel.dart';
import 'category_products_screen.dart';
import 'cart_screen.dart';
import 'notifications_screen.dart';
import 'product_detail_screen.dart';
import 'profile_screen.dart';
import 'widgets/catalog_state_views.dart';
import 'widgets/product_card.dart';
import 'widgets/product_image.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeViewModel>().loadInitial();
      context.read<CartViewModel>().fetchCart(); // Sinkron badge keranjang dari server
    });
  }

  void _openProfile() {
    setState(() => _selectedTab = 3);
  }

  void _openCart() {
    setState(() => _selectedTab = 1);
  }

  void _openProductDetail(ProductModel product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ProductDetailPage(productId: product.id, initialProduct: product),
      ),
    );
  }

  Future<void> _quickAddToCart(ProductModel product) async {
    final cart = context.read<CartViewModel>();
    final added = await cart.addProduct(product, 1);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added
              ? '${product.name} ditambahkan ke keranjang.'
              : (cart.errorMessage ?? 'Stok ${product.name} tidak mencukupi.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final cartCount = context.watch<CartViewModel>().itemCount;
    final unread = context.watch<NotificationViewModel>().unreadCount;
    final products = vm.products;

    return Scaffold(
      body: IndexedStack(
        index: _selectedTab,
        children: [
          RefreshIndicator(
            color: AppColors.primary,
            onRefresh: vm.loadInitial,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.pastelPink.withValues(alpha: 0.65),
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(28),
                      ),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _HomeHeader(
                              userName: vm.userName,
                              subtitle: 'Pesan dessert favoritmu secara online',
                              cartCount: cartCount,
                              onProfileTap: _openProfile,
                              onCartTap: _openCart,
                            ),
                            const SizedBox(height: 14),
                            _SearchLauncherBar(
                              onTap: () =>
                                  Navigator.pushNamed(context, '/search'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _PromoHighlightBanner(
                          featuredProduct: vm.featuredProduct,
                          onTapProduct: _openProductDetail,
                          onBrowseCategories: () =>
                              Navigator.pushNamed(context, '/categories'),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Kategori Pilihan',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            TextButton(
                              onPressed: () =>
                                  Navigator.pushNamed(context, '/categories'),
                              child: const Text('Lihat Semua'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _CategoryStrip(
                          categories: vm.categories,
                          selectedCategoryId: vm.selectedCategoryId,
                          onSelect: vm.selectCategory,
                          onLongPressCategory: (cat) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CategoryProductsPage(
                                  categoryId: cat.id,
                                  initialCategory: cat,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Hanya Untukmu',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            PopupMenuButton<ProductSortOption>(
                              initialValue: vm.sortOption,
                              onSelected: vm.setSortOption,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              itemBuilder: (_) => ProductSortOption.values
                                  .map(
                                    (opt) => PopupMenuItem(
                                      value: opt,
                                      child: Text(opt.label),
                                    ),
                                  )
                                  .toList(),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.tune_rounded,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      vm.sortOption.label,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                if (vm.isLoading && products.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (vm.errorMessage != null && products.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: CatalogStateView(
                      icon: Icons.cloud_off_rounded,
                      title: 'Gagal memuat menu',
                      subtitle: vm.errorMessage!,
                      actionLabel: 'Coba Lagi',
                      onAction: vm.loadInitial,
                    ),
                  )
                else if (products.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: CatalogStateView(
                      icon: Icons.bakery_dining_outlined,
                      badgeColor: AppColors.pastelPeach,
                      title: 'Belum ada menu di kategori ini',
                      subtitle:
                          'Coba pilih kategori lain atau tarik ke bawah untuk memuat ulang.',
                      actionLabel: vm.selectedCategoryId != null
                          ? 'Tampilkan Semua'
                          : null,
                      onAction: vm.selectedCategoryId != null
                          ? () => vm.selectCategory(null)
                          : null,
                    ),
                  )
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.78,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final item = products[index];
                        return ProductCard(
                          product: item,
                          onTap: () => _openProductDetail(item),
                          onAddToCart: () => _quickAddToCart(item),
                        );
                      }, childCount: products.length),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                      child: vm.hasMore
                          ? OutlinedButton(
                              onPressed:
                                  vm.isLoadingMore ? null : vm.loadMore,
                              child: vm.isLoadingMore
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Muat Menu Lainnya'),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const CartScreen(),
          const NotificationsScreen(),
          ChangeNotifierProvider(
            create: (_) => ProfileViewModel(),
            child: const ProfileScreen(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) {
          setState(() => _selectedTab = index);
          if (index == 0) {
            context.read<HomeViewModel>().refreshUserGreeting();
          }
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.shopping_bag_rounded),
            ),
            label: 'Keranjang',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.notifications_none_rounded),
            ),
            selectedIcon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.notifications_rounded),
            ),
            label: 'Notifikasi',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  final String? userName;
  final String subtitle;
  final int cartCount;
  final VoidCallback onProfileTap;
  final VoidCallback onCartTap;

  const _HomeHeader({
    required this.userName,
    required this.subtitle,
    required this.cartCount,
    required this.onProfileTap,
    required this.onCartTap,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = (userName != null && userName!.trim().isNotEmpty)
        ? userName!
        : 'Sweetie';

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hai, $displayName!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textPrimary.withValues(alpha: 0.78),
                    ),
              ),
            ],
          ),
        ),
        Badge(
          isLabelVisible: cartCount > 0,
          label: Text('$cartCount'),
          backgroundColor: AppColors.primary,
          child: _CircleActionIcon(
            icon: Icons.shopping_bag_outlined,
            tooltip: 'Keranjang',
            bgColor: AppColors.sageLeaf.withValues(alpha: 0.5),
            onTap: onCartTap,
          ),
        ),
        const SizedBox(width: 8),
        _CircleActionIcon(
          icon: Icons.person_outline_rounded,
          tooltip: 'Profil',
          bgColor: AppColors.card,
          onTap: onProfileTap,
        ),
      ],
    );
  }
}

class _CircleActionIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color bgColor;
  final VoidCallback onTap;

  const _CircleActionIcon({
    required this.icon,
    required this.tooltip,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor.withValues(alpha: 0.7),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, size: 22, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _SearchLauncherBar extends StatelessWidget {
  final VoidCallback onTap;

  const _SearchLauncherBar({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: AppColors.primary),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Cari kue, cookies, atau minuman lucu...',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(
                Icons.tune_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromoHighlightBanner extends StatelessWidget {
  final ProductModel? featuredProduct;
  final ValueChanged<ProductModel> onTapProduct;
  final VoidCallback onBrowseCategories;

  const _PromoHighlightBanner({
    required this.featuredProduct,
    required this.onTapProduct,
    required this.onBrowseCategories,
  });

  @override
  Widget build(BuildContext context) {
    final item = featuredProduct;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.blushPetal,
            AppColors.sageLeaf.withValues(alpha: 0.42),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    'Rekomendasi Hari Ini',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item?.name ?? 'Manisnya Hari Ini Menantimu',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 4),
                Text(
                  item != null
                      ? item.formattedPrice
                      : 'Pilih dessert dan minuman favoritmu sekarang.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.textPrimary),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: item != null
                      ? () => onTapProduct(item)
                      : onBrowseCategories,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(item != null ? 'Lihat Menu' : 'Lihat Kategori'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(20),
            ),
            child: item != null
                ? PastelNetworkImage(
                    imageUrl: item.imageUrl,
                    isRenderable: item.hasRenderableImage,
                    colorSeed: item.id,
                    borderRadius: BorderRadius.circular(20),
                  )
                : Padding(
                    padding: const EdgeInsets.all(16),
                    child: Image.asset(
                      'assets/logo rootie.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.cake_outlined,
                        size: 42,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  final List<dynamic> categories;
  final int? selectedCategoryId;
  final ValueChanged<int?> onSelect;
  final ValueChanged<dynamic> onLongPressCategory;

  const _CategoryStrip({
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelect,
    required this.onLongPressCategory,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            final selected = selectedCategoryId == null;
            return _CategoryChip(
              label: 'Semua',
              icon: Icons.auto_awesome_outlined,
              pastelColor: AppColors.pastelPink,
              selected: selected,
              onTap: () => onSelect(null),
            );
          }
          final cat = categories[index - 1];
          final selected = selectedCategoryId == cat.id;
          return GestureDetector(
            onLongPress: () => onLongPressCategory(cat),
            child: _CategoryChip(
              label: cat.name,
              icon: categoryIconFor('${cat.name} ${cat.slug}'),
              pastelColor: pastelColorFor(index),
              selected: selected,
              onTap: () => onSelect(cat.id),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color pastelColor;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.pastelColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : pastelColor.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
