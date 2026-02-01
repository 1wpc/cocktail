
import 'package:get/get.dart';
import '../services/storage_service.dart';

class CabinetController extends GetxController {
  final StorageService _storageService = Get.find<StorageService>();
  var myIngredients = <String>[].obs;

  @override
  void onInit() {
    super.onInit();
    _loadIngredients();
  }

  void _loadIngredients() async {
    final ingredients = await _storageService.getSavedIngredients();
    myIngredients.assignAll(ingredients);
  }

  Future<void> addIngredient(String ingredient) async {
    if (!myIngredients.contains(ingredient)) {
      await _storageService.addIngredient(ingredient);
      myIngredients.add(ingredient);
    }
  }

  Future<void> removeIngredient(String ingredient) async {
    if (myIngredients.contains(ingredient)) {
      await _storageService.removeIngredient(ingredient);
      myIngredients.remove(ingredient);
    }
  }
  
  bool hasIngredient(String ingredient) {
    return myIngredients.contains(ingredient);
  }
}
