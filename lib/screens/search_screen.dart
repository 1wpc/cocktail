
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import '../controllers/cocktail_controller.dart';
import '../widgets/cocktail_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final CocktailController _controller = Get.find<CocktailController>();
  late TabController _tabController;

  final List<String> _tabTitles = ['基酒', '调味酒', '软饮', '配料'];
  final List<String> _categoryKeys = ['base_spirit', 'modifier', 'soft_drink', 'additive'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    _controller.searchCocktails(query);
    _showResultsSheet();
  }

  void _showResultsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.8,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              Container(
                height: 5,
                width: 40,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[700],
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '筛选结果',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Obx(() => Text(
                      '${_controller.searchResults.length} 个配方',
                      style: const TextStyle(color: Colors.grey),
                    )),
                  ],
                ),
              ),
              Expanded(
                child: Obx(() {
                  if (_controller.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (_controller.searchResults.isEmpty) {
                    return const Center(
                      child: Text('未找到匹配的配方', style: TextStyle(color: Colors.grey)),
                    );
                  }

                  return MasonryGridView.count(
                    controller: scrollController,
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    padding: const EdgeInsets.all(16),
                    itemCount: _controller.searchResults.length,
                    itemBuilder: (context, index) {
                      return CocktailCard(cocktail: _controller.searchResults[index]);
                    },
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header & Search
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '探索',
                    style: Theme.of(context).textTheme.displayLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    onSubmitted: _onSearch,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: '搜索鸡尾酒...',
                      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                      prefixIcon: const Icon(Icons.search, color: Color(0xFFD4AF37)),
                      filled: true,
                      fillColor: const Color(0xFF2C2C2C),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    ),
                  ),
                ],
              ),
            ),

            // Selected Ingredients
            Obx(() {
              if (_controller.selectedIngredients.isEmpty) return const SizedBox.shrink();
              return Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ActionChip(
                      label: const Text('清除全部'),
                      onPressed: _controller.clearIngredientFilter,
                      backgroundColor: Colors.red.withValues(alpha: 0.2),
                      labelStyle: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(width: 8),
                    ..._controller.selectedIngredients.map((ing) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Chip(
                        label: Text(ing),
                        backgroundColor: const Color(0xFFD4AF37),
                        labelStyle: const TextStyle(color: Colors.black),
                        deleteIcon: const Icon(Icons.close, size: 18, color: Colors.black54),
                        onDeleted: () => _controller.toggleIngredientFilter(ing),
                      ),
                    )),
                  ],
                ),
              );
            }),

            const SizedBox(height: 8),

            // Category Tabs
            TabBar(
              controller: _tabController,
              isScrollable: false,
              labelColor: const Color(0xFFD4AF37),
              unselectedLabelColor: Colors.grey,
              indicatorColor: const Color(0xFFD4AF37),
              tabs: _tabTitles.map((t) => Tab(text: t)).toList(),
            ),

            // Ingredients Grid
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: _categoryKeys.map((key) {
                  return Obx(() {
                    final ingredients = _controller.categorizedIngredients[key] ?? [];
                    if (ingredients.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ingredients.map((ing) {
                          return Obx(() {
                            final isSelected = _controller.selectedIngredients.contains(ing);
                            return FilterChip(
                              label: Text(ing),
                              selected: isSelected,
                              onSelected: (_) => _controller.toggleIngredientFilter(ing),
                              selectedColor: const Color(0xFFD4AF37),
                              checkmarkColor: Colors.black,
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.black : Colors.white70,
                              ),
                              backgroundColor: const Color(0xFF2C2C2C),
                            );
                          });
                        }).toList(),
                      ),
                    );
                  });
                }).toList(),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Obx(() {
        if (_controller.selectedIngredients.isEmpty && _controller.searchResults.isEmpty) {
          return const SizedBox.shrink();
        }
        return FloatingActionButton.extended(
          onPressed: _showResultsSheet,
          backgroundColor: const Color(0xFFD4AF37),
          icon: const Icon(Icons.wine_bar, color: Colors.black),
          label: Text(
            '查看 ${_controller.searchResults.length} 个结果',
            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
        );
      }),
    );
  }
}
