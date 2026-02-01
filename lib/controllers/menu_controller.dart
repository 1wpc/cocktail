
import 'package:get/get.dart';
import '../models/cocktail.dart';
import '../services/api_service.dart';
import '../services/translation_service.dart';
import 'cabinet_controller.dart';

class MenuController extends GetxController {
  final ApiService _apiService = ApiService();
  final CabinetController _cabinet = Get.find<CabinetController>();
  final TranslationService _translationService = Get.find<TranslationService>();

  var strictMatchCocktails = <Cocktail>[].obs;
  var extendedMatchCocktails = <Cocktail>[].obs;
  
  // Store missing ingredients count for extended matches
  var missingIngredientsMap = <String, List<String>>{}.obs; // cocktailId -> missingIngredients

  var isLoading = false.obs;
  var progress = 0.0.obs;

  @override
  void onInit() {
    super.onInit();
    // Re-generate menu when cabinet changes (debounced)
    debounce(_cabinet.myIngredients, (_) => generateMenu(), time: const Duration(seconds: 2));
  }

  Future<void> generateMenu() async {
    if (_cabinet.myIngredients.isEmpty) {
      strictMatchCocktails.clear();
      extendedMatchCocktails.clear();
      return;
    }

    isLoading.value = true;
    progress.value = 0.0;
    strictMatchCocktails.clear();
    extendedMatchCocktails.clear();
    missingIngredientsMap.clear();

    try {
      final Set<String> allPossibleIds = {};
      final List<String> userIngredients = _cabinet.myIngredients;

      // 1. Fetch simplified cocktails for EACH ingredient
      int doneCount = 0;
      for (var ing in userIngredients) {
        final drinks = await _apiService.searchByIngredient(ing);
        for (var d in drinks) {
          allPossibleIds.add(d.id);
        }
        doneCount++;
        progress.value = (doneCount / userIngredients.length) * 0.3; // 30% progress
      }

      // 2. Fetch DETAILS for these cocktails (limited to avoid overload)
      // If list is too big, maybe limit or shuffle?
      // Let's take up to 50 for now to be safe.
      List<String> idsToFetch = allPossibleIds.toList();
      if (idsToFetch.length > 50) {
        idsToFetch.shuffle();
        idsToFetch = idsToFetch.sublist(0, 50);
      }

      final List<Cocktail> detailedCocktails = [];
      doneCount = 0;
      
      // Parallel fetch with batching (size 5) to respect potential rate limits
      for (int i = 0; i < idsToFetch.length; i += 5) {
        final end = (i + 5 < idsToFetch.length) ? i + 5 : idsToFetch.length;
        final batch = idsToFetch.sublist(i, end);
        
        final results = await Future.wait(
          batch.map((id) => _apiService.getCocktailById(id)),
        );
        
        for (var c in results) {
          if (c != null) detailedCocktails.add(c);
        }
        
        doneCount += batch.length;
        progress.value = 0.3 + (doneCount / idsToFetch.length) * 0.6; // 30% -> 90%
      }

      // 3. Translate names (optional/lazy) and Filter
      // We can translate details later on display or now.
      // Let's translate now for simplicity if list is small.
      await _translateAndFilter(detailedCocktails, userIngredients);

    } catch (e) {
      print('Menu generation error: $e');
    } finally {
      isLoading.value = false;
      progress.value = 1.0;
    }
  }

  Future<void> _translateAndFilter(List<Cocktail> cocktails, List<String> myIngredients) async {
    final lowerMyIngs = myIngredients.map((e) => e.toLowerCase()).toSet();
    
    final List<Cocktail> strict = [];
    final List<Cocktail> extended = [];

    for (var c in cocktails) {
      // Translate first using batch
      if (c.categoryZh == null) {
        final List<String> batch = [c.category, ...c.ingredients];
        final results = await _translationService.translateBatch(batch);
        if (results.length == batch.length) {
          c.categoryZh = results[0];
          c.ingredientsZh = results.sublist(1);
        } else {
            // Fallback for category if batch fails
            c.categoryZh = await _translationService.translate(c.category);
        }
      }

      // Check ingredients
      final List<String> missingZh = [];

      for (int i = 0; i < c.ingredients.length; i++) {
        final ing = c.ingredients[i];
        final cleanIng = ing.trim().toLowerCase();
        
        bool hasIt = false;
        for (var my in lowerMyIngs) {
           if (my == cleanIng || my.contains(cleanIng) || cleanIng.contains(my)) {
             hasIt = true;
             break;
           }
        }
        
        if (!hasIt) {
          // Get translated name if available
          if (c.ingredientsZh != null && i < c.ingredientsZh!.length) {
              missingZh.add(c.ingredientsZh![i]);
          } else {
              missingZh.add(ing);
          }
        }
      }

      if (missingZh.isEmpty) {
        strict.add(c);
      } else if (missingZh.length <= 2) {
        extended.add(c);
        missingIngredientsMap[c.id] = missingZh;
      }
    }

    strictMatchCocktails.assignAll(strict);
    extendedMatchCocktails.assignAll(extended);
  }
}
