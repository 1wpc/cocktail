
import 'package:get/get.dart';
import '../models/cocktail.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';

class CocktailController extends GetxController {
  final ApiService _apiService = ApiService();
  final TranslationService _translationService = Get.find<TranslationService>();
  final StorageService _storageService = Get.find<StorageService>();
  
  var searchResults = <Cocktail>[].obs;
  var randomCocktails = <Cocktail>[].obs;
  var isLoading = false.obs;
  var error = ''.obs;

  // Search Page State
  var categorizedIngredients = <String, List<String>>{}.obs;
  var selectedIngredients = <String>[].obs;

  @override
  void onInit() {
    super.onInit();
    if (randomCocktails.isEmpty) {
      fetchRandomCocktails();
    }
    loadCategorizedIngredients();
  }

  Future<void> loadCategorizedIngredients() async {
    try {
      final ingredients = await _apiService.getAllIngredients(); // Ensures init
      final map = _apiService.localIngredientsMap;
      
      final categorized = <String, List<String>>{
        'base_spirit': [],
        'modifier': [],
        'soft_drink': [],
        'additive': [],
      };

      map.forEach((key, value) {
        if (value is Map && value.containsKey('category')) {
          final cat = value['category'] as String;
          if (categorized.containsKey(cat)) {
            categorized[cat]!.add(key);
          }
        }
      });
      
      // Sort each list
      categorized.forEach((key, list) => list.sort());
      
      categorizedIngredients.assignAll(categorized);
    } catch (e) {
      print('Error loading categorized ingredients: $e');
    }
  }

  void toggleIngredientFilter(String ingredient) {
    if (selectedIngredients.contains(ingredient)) {
      selectedIngredients.remove(ingredient);
    } else {
      selectedIngredients.add(ingredient);
    }
    _applyIngredientFilter();
  }

  void clearIngredientFilter() {
    selectedIngredients.clear();
    searchResults.clear();
  }

  Future<void> _applyIngredientFilter() async {
    if (selectedIngredients.isEmpty) {
      searchResults.clear();
      return;
    }

    isLoading.value = true;
    try {
      final all = _apiService.localCocktails;
      final results = all.where((c) {
        // Check if cocktail contains ALL selected ingredients
        final cIngredients = c.ingredients.map((e) => e.toLowerCase()).toSet();
        return selectedIngredients.every((selected) => 
          cIngredients.any((cIng) => cIng.contains(selected.toLowerCase()))
        );
      }).toList();

      // Translate results if needed (lazy translation)
      for (var c in results) {
        // Basic translation for list view
        if (c.categoryZh == null) {
             // We can trigger background translation here
             translateCocktail(c);
        }
      }

      searchResults.assignAll(results);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> searchCocktails(String query) async {
    if (query.isEmpty) return;
    
    isLoading.value = true;
    error.value = '';

    try {
      final results = await _apiService.searchCocktails(query);
      searchResults.assignAll(results);
      _translateList(searchResults);
    } catch (e) {
      error.value = 'Failed to load cocktails';
      searchResults.clear();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchRandomCocktails() async {
    isLoading.value = true;
    try {
      final results = await _apiService.getRandomCocktails();
      randomCocktails.assignAll(results);
      _translateList(randomCocktails);
    } catch (e) {
      error.value = 'Failed to load random cocktails';
    } finally {
      isLoading.value = false;
    }
  }
  
  void _translateList(RxList<Cocktail> list) async {
    for (var cocktail in list) {
      await translateCocktail(cocktail);
      list.refresh();
    }
  }
  
  Future<void> translateCocktail(Cocktail cocktail) async {
    // 1. Fetch Image URL if missing (because local data has no images)
    if (cocktail.imageUrl.isEmpty) {
      // Check cache first
      final cachedUrl = await _storageService.getImageUrl(cocktail.name);
      
      if (cachedUrl != null && cachedUrl.isNotEmpty) {
        cocktail.imageUrl = cachedUrl;
      } else {
        // Fetch from API
        final url = await _apiService.fetchImageUrl(cocktail.name);
        if (url != null) {
          cocktail.imageUrl = url;
          await _storageService.saveImageUrl(cocktail.name, url);
        }
      }
    }

    if (cocktail.categoryZh != null) return;
    
    // Batch translate Category and Ingredients (Name skipped as requested)
    final List<String> batch = [
      cocktail.category,
      ...cocktail.ingredients
    ];
    
    final results = await _translationService.translateBatch(batch);
    
    if (results.length == batch.length) {
      cocktail.categoryZh = results[0];
      cocktail.ingredientsZh = results.sublist(1);
    }
    
    if (cocktail.instructions.isNotEmpty) {
      cocktail.instructionsZh = await _translationService.translate(cocktail.instructions);
    }
  }
  
  Future<Cocktail?> getCocktailById(String id) async {
    try {
      final cocktail = await _apiService.getCocktailById(id);
      if (cocktail != null) {
        await translateCocktail(cocktail);
      }
      return cocktail;
    } catch (e) {
      return null;
    }
  }
  
  Future<List<Cocktail>> searchByIngredient(String ingredient) async {
    isLoading.value = true;
    try {
      final results = await _apiService.searchByIngredient(ingredient);
      // Translate concurrently for speed in this case since we return the list
      // But we don't want to block too long.
      // Let's just return and let them be translated if accessed via controller methods?
      // Or just translate names.
      for (var c in results) {
        c.nameZh = await _translationService.translate(c.name);
      }
      return results;
    } catch (e) {
      return [];
    } finally {
      isLoading.value = false;
    }
  }

  Future<List<String>> getAllIngredients() async {
    try {
      return await _apiService.getAllIngredients();
    } catch (e) {
      return [];
    }
  }
}
