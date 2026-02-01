
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import '../controllers/menu_controller.dart' as mc; // Alias to avoid conflict
import '../widgets/cocktail_card.dart';
import '../models/cocktail.dart';

class MyMenuScreen extends StatefulWidget {
  const MyMenuScreen({super.key});

  @override
  State<MyMenuScreen> createState() => _MyMenuScreenState();
}

class _MyMenuScreenState extends State<MyMenuScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final mc.MenuController _controller = Get.find<mc.MenuController>();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Initial generation if empty
    if (_controller.strictMatchCocktails.isEmpty && 
        _controller.extendedMatchCocktails.isEmpty && 
        !_controller.isLoading.value) {
       _controller.generateMenu();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '智能酒单',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        backgroundColor: const Color(0xFF121212),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFD4AF37),
          labelColor: const Color(0xFFD4AF37),
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: '完美匹配'),
            Tab(text: '尝试新口味'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _controller.generateMenu(),
          ),
        ],
      ),
      body: Obx(() {
        if (_controller.isLoading.value) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  '正在分析你的酒柜...\n${(_controller.progress.value * 100).toInt()}%',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          );
        }

        return TabBarView(
          controller: _tabController,
          children: [
            _buildCocktailGrid(_controller.strictMatchCocktails, isStrict: true),
            _buildCocktailGrid(_controller.extendedMatchCocktails, isStrict: false),
          ],
        );
      }),
    );
  }

  Widget _buildCocktailGrid(List<Cocktail> cocktails, {required bool isStrict}) {
    if (cocktails.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text(
            isStrict 
              ? '没有找到完全匹配的鸡尾酒。\n试着多添加一些基酒（如金酒、伏特加）！' 
              : '没有推荐的鸡尾酒。',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white54, fontSize: 16),
          ),
        ),
      );
    }

    return MasonryGridView.count(
      padding: const EdgeInsets.all(16),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      itemCount: cocktails.length,
      itemBuilder: (context, index) {
        final cocktail = cocktails[index];
        return Column(
          children: [
            CocktailCard(cocktail: cocktail),
            if (!isStrict) ...[
              const SizedBox(height: 8),
              _buildMissingIngredientsInfo(cocktail),
            ]
          ],
        );
      },
    );
  }

  Widget _buildMissingIngredientsInfo(Cocktail cocktail) {
    final missing = _controller.missingIngredientsMap[cocktail.id] ?? [];
    if (missing.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '缺少材料:',
            style: TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: missing.map((ing) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                ing,
                style: const TextStyle(color: Colors.white70, fontSize: 10),
              ),
            )).toList(),
          ),
        ],
      ),
    );
  }
}
