
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'controllers/cocktail_controller.dart';
import 'controllers/cabinet_controller.dart';
import 'controllers/menu_controller.dart' as mc;
import 'services/storage_service.dart';
import 'services/translation_service.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Services
  final storageService = StorageService();
  await storageService.init();
  Get.put(storageService);
  Get.put(TranslationService());

  // Initialize Controllers
  Get.put(CocktailController());
  Get.put(CabinetController());
  Get.put(mc.MenuController());

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Cocktail Bar',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        primaryColor: const Color(0xFFD4AF37), // Gold
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFD4AF37),
          secondary: Color(0xFFE0E0E0),
          surface: Color(0xFF1E1E1E),
        ),
        textTheme: TextTheme(
          displayLarge: GoogleFonts.playfairDisplay(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: const Color(0xFFD4AF37),
          ),
          titleLarge: GoogleFonts.playfairDisplay(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
          bodyLarge: GoogleFonts.lato(
            fontSize: 16,
            color: Colors.white70,
          ),
          bodyMedium: GoogleFonts.lato(
            fontSize: 14,
            color: Colors.white60,
          ),
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
