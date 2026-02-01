
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/cabinet_controller.dart';
import '../controllers/cocktail_controller.dart';
import '../widgets/cocktail_card.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class CabinetScreen extends StatelessWidget {
  const CabinetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final CabinetController cabinet = Get.find<CabinetController>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '我的酒柜',
                    style: Theme.of(context).textTheme.displayLarge,
                  ),
                  IconButton(
                    onPressed: () => _showAddIngredientDialog(context),
                    icon: const Icon(Icons.add_circle, color: Color(0xFFD4AF37), size: 32),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Obx(() {
                if (cabinet.myIngredients.isEmpty) {
                  return Center(
                    child: Text(
                      '你的酒柜是空的。\n添加一些原材料开始调酒！',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: cabinet.myIngredients.length,
                  itemBuilder: (context, index) {
                    final ingredient = cabinet.myIngredients[index];
                    return Dismissible(
                      key: Key(ingredient),
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (direction) {
                        cabinet.removeIngredient(ingredient);
                      },
                      child: Card(
                        color: const Color(0xFF2C2C2C),
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          title: Text(
                            ingredient,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white54),
                          onTap: () {
                            Get.to(() => IngredientCocktailsScreen(ingredient: ingredient));
                          },
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddIngredientDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => const AddIngredientSheet(),
    );
  }
}

class AddIngredientSheet extends StatefulWidget {
  const AddIngredientSheet({super.key});

  @override
  State<AddIngredientSheet> createState() => _AddIngredientSheetState();
}

class _AddIngredientSheetState extends State<AddIngredientSheet> {
  List<String> _allIngredients = [];
  List<String> _filteredIngredients = [];
  final TextEditingController _controller = TextEditingController();
  bool _isLoading = true;
  final CocktailController _cocktailController = Get.find<CocktailController>();
  final CabinetController _cabinetController = Get.find<CabinetController>();

  @override
  void initState() {
    super.initState();
    _fetchIngredients();
  }

  Future<void> _fetchIngredients() async {
    final ingredients = await _cocktailController.getAllIngredients();
    if (mounted) {
      setState(() {
        _allIngredients = ingredients;
        _filteredIngredients = ingredients;
        _isLoading = false;
      });
    }
  }

  void _filterIngredients(String query) {
    setState(() {
      _filteredIngredients = _allIngredients
          .where((ingredient) => ingredient.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '添加原材料',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: _filterIngredients,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: '搜索原材料...',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
              prefixIcon: const Icon(Icons.search, color: Color(0xFFD4AF37)),
              filled: true,
              fillColor: const Color(0xFF2C2C2C),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _filteredIngredients.length,
                    itemBuilder: (context, index) {
                      final ingredient = _filteredIngredients[index];
                      
                      return Obx(() {
                        final isAdded = _cabinetController.hasIngredient(ingredient);
                        
                        return ListTile(
                          title: Text(ingredient, style: const TextStyle(color: Colors.white)),
                          trailing: isAdded
                              ? const Icon(Icons.check_circle, color: Color(0xFFD4AF37))
                              : const Icon(Icons.add_circle_outline, color: Colors.white54),
                          onTap: () {
                            if (!isAdded) {
                              _cabinetController.addIngredient(ingredient);
                            } else {
                              _cabinetController.removeIngredient(ingredient);
                            }
                          },
                        );
                      });
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class IngredientCocktailsScreen extends StatelessWidget {
  final String ingredient;
  final CocktailController _controller = Get.find<CocktailController>();

  IngredientCocktailsScreen({super.key, required this.ingredient});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('$ingredient Cocktails'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: FutureBuilder(
        future: _controller.searchByIngredient(ingredient),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Error loading cocktails', style: TextStyle(color: Colors.red)));
          }
          
          final cocktails = snapshot.data as List<dynamic>? ?? [];
          
          if (cocktails.isEmpty) {
            return const Center(child: Text('No cocktails found'));
          }

          return MasonryGridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            padding: const EdgeInsets.all(16),
            itemCount: cocktails.length,
            itemBuilder: (context, index) {
              return CocktailCard(cocktail: cocktails[index]);
            },
          );
        },
      ),
    );
  }
}
