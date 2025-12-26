import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/di/injection_container.dart' as di;
import 'features/pokemon/data/models/pokemon_model.dart';
import 'features/pokemon/presentation/pages/pokemon_list_page.dart';

void main() async {
  // Ensure Flutter is initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive for local storage
  await Hive.initFlutter();

  // Register Hive adapters
  Hive.registerAdapter(PokemonModelAdapter());

  // // Open Hive boxes
  // await Hive.openBox<PokemonModel>('pokemon_cache');
  // await Hive.openBox<DateTime>('cache_metadata');
  // await Hive.openBox<int>('favorites');

  // Initialize dependency injection
  await di.init();

  runApp(const CleanPokedexApp());
}

class CleanPokedexApp extends StatelessWidget {
  const CleanPokedexApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Clean Pokédex',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.red,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
      ),
      home: const PokemonListPage(),
    );
  }
}
