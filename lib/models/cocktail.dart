
class Cocktail {
  final String id;
  final String name;
  final String category;
  final String alcoholic;
  final String glass;
  final String instructions;
  String imageUrl; // Made mutable to allow updating after fetching
  final List<String> ingredients;
  final List<String> measures;

  // Translated fields (mutable)
  String? nameZh;
  String? instructionsZh;
  String? categoryZh;
  List<String>? ingredientsZh;

  Cocktail({
    required this.id,
    required this.name,
    required this.category,
    required this.alcoholic,
    required this.glass,
    required this.instructions,
    required this.imageUrl,
    required this.ingredients,
    required this.measures,
  });

  factory Cocktail.fromJson(Map<String, dynamic> json) {
    List<String> ingredients = [];
    List<String> measures = [];

    for (int i = 1; i <= 15; i++) {
      String? ingredient = json['strIngredient$i'];
      String? measure = json['strMeasure$i'];

      if (ingredient != null && ingredient.isNotEmpty) {
        ingredients.add(ingredient);
        measures.add(measure ?? '');
      }
    }

    return Cocktail(
      id: json['idDrink'] ?? '',
      name: json['strDrink'] ?? '',
      category: json['strCategory'] ?? '',
      alcoholic: json['strAlcoholic'] ?? '',
      glass: json['strGlass'] ?? '',
      instructions: json['strInstructions'] ?? '',
      imageUrl: json['strDrinkThumb'] ?? '',
      ingredients: ingredients,
      measures: measures,
    );
  }

  factory Cocktail.fromLocalJson(Map<String, dynamic> json) {
    List<String> ingredients = [];
    List<String> measures = [];

    if (json['ingredients'] != null) {
      for (var ing in json['ingredients']) {
        if (ing['ingredient'] != null) {
          ingredients.add(ing['ingredient']);
          String measure = '';
          if (ing['amount'] != null) {
            measure += '${ing['amount']} ';
          }
          if (ing['unit'] != null) {
            measure += ing['unit'];
          }
          measures.add(measure.trim());
        }
      }
    }

    return Cocktail(
      id: json['name'] ?? '', // Use name as ID for local data
      name: json['name'] ?? '',
      category: json['category'] ?? '',
      alcoholic: 'Alcoholic', // Default to Alcoholic as data doesn't specify
      glass: json['glass'] ?? '',
      instructions: json['preparation'] ?? '',
      imageUrl: '', // Will be fetched separately
      ingredients: ingredients,
      measures: measures,
    );
  }
}
