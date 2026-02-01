
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/cocktail.dart';
import '../controllers/cocktail_controller.dart';

class CocktailDetailScreen extends StatefulWidget {
  final Cocktail cocktail;

  const CocktailDetailScreen({super.key, required this.cocktail});

  @override
  State<CocktailDetailScreen> createState() => _CocktailDetailScreenState();
}

class _CocktailDetailScreenState extends State<CocktailDetailScreen> {
  Cocktail? _fullDetails;
  bool _isLoading = true;
  final CocktailController _controller = Get.find<CocktailController>();

  @override
  void initState() {
    super.initState();
    _loadFullDetails();
  }

  Future<void> _loadFullDetails() async {
    // If the passed cocktail already has instructions, we assume it's full details.
    if (widget.cocktail.instructions.isNotEmpty) {
      setState(() {
        _fullDetails = widget.cocktail;
        _isLoading = false;
      });
      await _ensureTranslated(widget.cocktail);
      return;
    }

    // Fetch full details
    final details = await _controller.getCocktailById(widget.cocktail.id);
    
    if (mounted) {
      setState(() {
        _fullDetails = details ?? widget.cocktail;
        _isLoading = false;
      });
      await _ensureTranslated(_fullDetails!);
    }
  }

  Future<void> _ensureTranslated(Cocktail cocktail) async {
    await _controller.translateCocktail(cocktail);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cocktail = _fullDetails ?? widget.cocktail;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: const Color(0xFF121212),
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                cocktail.nameZh ?? cocktail.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                ),
              ),
              background: Hero(
                tag: cocktail.id,
                child: cocktail.imageUrl.isNotEmpty 
                ? CachedNetworkImage(
                  imageUrl: cocktail.imageUrl,
                  fit: BoxFit.cover,
                  color: Colors.black.withValues(alpha: 0.3),
                  colorBlendMode: BlendMode.darken,
                  errorWidget: (context, url, error) => Container(
                    color: Colors.grey[900],
                    child: const Icon(Icons.local_bar, size: 64, color: Colors.white24),
                  ),
                )
                : Container(
                    color: Colors.grey[900],
                    child: const Icon(Icons.local_bar, size: 64, color: Colors.white24),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow(context, cocktail),
                  const SizedBox(height: 24),
                  if (_isLoading)
                     const Center(child: CircularProgressIndicator())
                  else ...[
                    Text(
                      '原材料',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: const Color(0xFFD4AF37),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildIngredientsList(context, cocktail),
                    const SizedBox(height: 24),
                    Text(
                      '制作步骤',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: const Color(0xFFD4AF37),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      cocktail.instructionsZh ?? cocktail.instructions,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, Cocktail cocktail) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildInfoChip(context, Icons.local_bar, cocktail.glass),
        _buildInfoChip(context, Icons.category, cocktail.categoryZh ?? cocktail.category),
        _buildInfoChip(context, Icons.no_drinks, cocktail.alcoholic),
      ],
    );
  }

  Widget _buildInfoChip(BuildContext context, IconData icon, String label) {
    if (label.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        Icon(icon, color: Colors.white54, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildIngredientsList(BuildContext context, Cocktail cocktail) {
    return Column(
      children: List.generate(cocktail.ingredients.length, (index) {
        final originalIngredient = cocktail.ingredients[index];
        final ingredient = (cocktail.ingredientsZh != null && index < cocktail.ingredientsZh!.length)
            ? cocktail.ingredientsZh![index]
            : originalIngredient;
            
        final measure = index < cocktail.measures.length ? cocktail.measures[index] : '';
        
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF2C2C2C),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  image: DecorationImage(
                    image: NetworkImage('https://www.thecocktaildb.com/images/ingredients/${Uri.encodeComponent(originalIngredient)}-Small.png'),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  ingredient,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              Text(
                measure,
                style: const TextStyle(
                  color: Color(0xFFD4AF37),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
