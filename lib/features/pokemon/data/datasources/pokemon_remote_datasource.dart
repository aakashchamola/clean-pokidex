import 'package:clean_pokidex/core/error/exceptions.dart';
import 'package:clean_pokidex/core/network/network_client.dart';
import 'package:clean_pokidex/features/pokemon/data/models/pokemon_model.dart';

/// Abstract contract for remote data source
abstract class PokemonRemoteDataSource {
  /// Fetches pokemon list from API
  /// Throws [ServerException] on error
  Future<List<PokemonModel>> fetchPokemonList(int limit, int offset);

  /// Fetches pokemon detail by name from API
  /// Throws [ServerException] on error
  Future<PokemonModel> fetchPokemonDetail(String name);
}

/// Implementation using NetworkClient (Dio)
class PokemonRemoteDataSourceImpl implements PokemonRemoteDataSource {
  final NetworkClient client;

  PokemonRemoteDataSourceImpl({required this.client});

  @override
  Future<List<PokemonModel>> fetchPokemonList(int limit, int offset) async {
    try {
      final response = await client.get(
        '/pokemon',
        queryParameters: {'limit': limit, 'offset': offset},
      );

      if (response.statusCode == 200) {
        final jsonData = response.data;
        final results = jsonData['results'] as List;

        // Extract basic info from list response
        return results.asMap().entries.map((entry) {
          final index = entry.key;
          final pokemon = entry.value;
          final name = pokemon['name'] as String;
          final id = offset + index + 1; // Calculate ID from offset

          // Create minimal Pokemon model for list view
          return PokemonModel(
            id: id,
            name: name,
            abilities: [], // Empty for list view
            baseExperience: 0, // Not needed for list view
            frontDefaultSprite:
                'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/$id.png',
          );
        }).toList();
      } else {
        throw ServerException();
      }
    } catch (e) {
      throw ServerException();
    }
  }

  @override
  Future<PokemonModel> fetchPokemonDetail(String name) async {
    try {
      final response = await client.get('/pokemon/$name');

      if (response.statusCode == 200) {
        return PokemonModel.fromJson(response.data);
      } else {
        throw ServerException();
      }
    } catch (e) {
      throw ServerException();
    }
  }
}
