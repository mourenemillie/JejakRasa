import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme.dart';
import '../viewmodels/home_viewmodel.dart';
import '../viewmodels/search_viewmodel.dart';
import 'product_detail_screen.dart';
import 'widgets/catalog_state_views.dart';
import 'widgets/product_card.dart';

/// Layar Hasil Search (`GET /products/search?keyword=...`).
class SearchScreen extends StatefulWidget {
  final String? initialKeyword;

  const SearchScreen({super.key, this.initialKeyword});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchC = TextEditingController();
  Timer? _debounce;

  static const _quickKeywords = [
    'Cake',
    'Cookies',
    'Matcha',
    'Latte',
    'Pudding',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialKeyword != null) {
      _searchC.text = widget.initialKeyword!;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SearchViewModel>().init(
        initialKeyword: widget.initialKeyword,
      );
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchC.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) {
        context.read<SearchViewModel>().search(value);
      }
    });
    setState(() {});
  }

  void _applyKeyword(String keyword) {
    _debounce?.cancel();
    _searchC.text = keyword;
    _searchC.selection = TextSelection.fromPosition(
      TextPosition(offset: keyword.length),
    );
    setState(() {});
    context.read<SearchViewModel>().search(keyword);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SearchViewModel>();
    final items = vm.results;

    return Scaffold(
      appBar: AppBar(title: const Text('Cari Menu')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: TextField(
              controller: _searchC,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: (v) {
                _debounce?.cancel();
                vm.search(v);
              },
              decoration: InputDecoration(
                hintText: 'Ketik nama kue, dessert, atau minuman...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchC.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchC.clear();
                          setState(() {});
                          vm.search('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          if (vm.hasSearched && vm.categories.isNotEmpty)
            SizedBox(
              height: 40,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(vm.sortOption.label),
                      selected: vm.sortOption != ProductSortOption.defaultOrder,
                      onSelected: (_) {
                        final values = ProductSortOption.values;
                        final next =
                            values[(vm.sortOption.index + 1) % values.length];
                        vm.setSortOption(next);
                      },
                    ),
                  ),
                  ...vm.categories.map(
                    (cat) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat.name),
                        selected: vm.filterCategoryId == cat.id,
                        onSelected: (_) => vm.setCategoryFilter(cat.id),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: Builder(
              builder: (context) {
                if (!vm.hasSearched) {
                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text(
                        'Pencarian Populer',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _quickKeywords
                            .map(
                              (kw) => ActionChip(
                                label: Text(kw),
                                avatar: const Icon(
                                  Icons.local_cafe_outlined,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                onPressed: () => _applyKeyword(kw),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 36),
                      const CatalogStateView(
                        icon: Icons.search_rounded,
                        badgeColor: AppColors.pastelLilac,
                        title: 'Mau cari camilan manis apa?',
                        subtitle: 'Ketik kata kunci di atas untuk menemukan kue atau minuman favoritmu.',
                      ),
                    ],
                  );
                }

                if (vm.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (vm.errorMessage != null) {
                  return CatalogStateView(
                    icon: Icons.cloud_off_rounded,
                    title: 'Pencarian gagal',
                    subtitle: vm.errorMessage!,
                    actionLabel: 'Coba Lagi',
                    onAction: () => vm.search(vm.lastKeyword),
                  );
                }

                if (items.isEmpty) {
                  return CatalogStateView(
                    icon: Icons.cookie_outlined,
                    badgeColor: AppColors.pastelPeach,
                    title: 'Yah, "${vm.lastKeyword}" belum ketemu~',
                    subtitle: 'Coba gunakan kata kunci lain atau hapus filter kategori.',
                    actionLabel: vm.filterCategoryId != null
                        ? 'Reset Filter'
                        : null,
                    onAction: vm.filterCategoryId != null
                        ? () => vm.setCategoryFilter(vm.filterCategoryId)
                        : null,
                  );
                }

                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                        child: Text(
                          'Menampilkan ${items.length} hasil untuk "${vm.lastKeyword}"',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.74,
                            ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final item = items[index];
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
                        }, childCount: items.length),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                        child: vm.hasMore
                            ? OutlinedButton(
                                onPressed: vm.isLoadingMore
                                    ? null
                                    : vm.loadMore,
                                child: vm.isLoadingMore
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Muat Hasil Lainnya'),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
