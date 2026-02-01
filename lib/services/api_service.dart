
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../models/cocktail.dart';

class ApiService {
  static const String _baseUrl = 'https://www.thecocktaildb.com/api/json/v1/1';
  
  List<Cocktail> _localCocktails = [];
  Map<String, dynamic> _localIngredients = {};
  bool _initialized = false;

  List<Cocktail> get localCocktails => _localCocktails;
  Map<String, dynamic> get localIngredientsMap => _localIngredients;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    
    try {
      final String recipesJson = await rootBundle.loadString('assets/data/recipes.json');
      final List<dynamic> recipesData = json.decode(recipesJson);
      _localCocktails = recipesData.map((json) => Cocktail.fromLocalJson(json)).toList();
      
      final String ingredientsJson = await rootBundle.loadString('assets/data/ingredients.json');
      _localIngredients = json.decode(ingredientsJson);
      
      _initialized = true;
    } catch (e) {
      print('Error loading local data: $e');
    }
  }

  Future<List<Cocktail>> searchCocktails(String query) async {
    await _ensureInitialized();
    if (query.isEmpty) return [];
    
    final lowerQuery = query.toLowerCase();
    return _localCocktails.where((c) => 
      c.name.toLowerCase().contains(lowerQuery)
    ).toList();
  }

  Future<List<Cocktail>> getRandomCocktails() async {
    await _ensureInitialized();
    if (_localCocktails.isEmpty) return [];
    
    final List<Cocktail> shuffled = List.from(_localCocktails)..shuffle();
    return shuffled.take(5).toList();
  }

  Future<Cocktail?> getCocktailById(String id) async {
    await _ensureInitialized();
    // ID in local data is the name
    try {
      return _localCocktails.firstWhere((c) => c.name == id);
    } catch (e) {
      return null;
    }
  }
  
  Future<List<Cocktail>> searchByIngredient(String ingredient) async {
    await _ensureInitialized();
    final lowerIng = ingredient.toLowerCase();
    
    return _localCocktails.where((c) {
      return c.ingredients.any((ing) => ing.toLowerCase().contains(lowerIng));
    }).toList();
  }

  Future<List<String>> getAllIngredients() async {
    await _ensureInitialized();
    if (_localIngredients.isNotEmpty) {
      final list = _localIngredients.keys.toList();
      list.sort();
      return list;
    }
    
    // Fallback to extracting from recipes if ingredients.json is just metadata
    final Set<String> ingredients = {};
    for (var c in _localCocktails) {
      ingredients.addAll(c.ingredients);
    }
    final list = ingredients.toList();
    list.sort();
    return list;
  }
  
  // Helper to get image URL from online API
  Future<String?> fetchImageUrl(String cocktailName) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/search.php?s=${Uri.encodeComponent(cocktailName)}'));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['drinks'] != null) {
          final firstMatch = data['drinks'][0];
          // Simple fuzzy match check
          if (firstMatch['strDrink'].toString().toLowerCase() == cocktailName.toLowerCase()) {
             return firstMatch['strDrinkThumb'];
          }
        }
      }
    } catch (e) {
      print('Error fetching image for $cocktailName: $e');
    }
    return null;
  }
}
