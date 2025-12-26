import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../bloc/favorites/favorites_bloc.dart';
import '../bloc/favorites/favorites_event.dart';
import '../bloc/favorites/favorites_state.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/error_widget.dart';
import '../widgets/loading_widget.dart';
import '../widgets/pokemon_card.dart';
import 'pokemon_detail_page.dart';

/// Favorites Page showing all favorited Pokémon
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<FavoritesBloc>()..add(const LoadFavoritesEvent()),
      child: const FavoritesView(),
    );
  }
}

class FavoritesView extends StatelessWidget {
  const FavoritesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favorites'), centerTitle: true),
      body: BlocBuilder<FavoritesBloc, FavoritesState>(
        builder: (context, state) {
          if (state is FavoritesLoading) {
            return const LoadingWidget(message: 'Loading favorites...');
          }

          if (state is FavoritesError) {
            return ErrorDisplay(
              message: state.message,
              onRetry: () {
                context.read<FavoritesBloc>().add(const LoadFavoritesEvent());
              },
            );
          }

          if (state is FavoritesLoaded) {
            if (state.favorites.isEmpty) {
              return const EmptyStateWidget(
                message: 'No favorites yet',
                icon: Icons.favorite_border,
                subtitle: 'Tap the heart icon on any Pokémon to add it here!',
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                context.read<FavoritesBloc>().add(const LoadFavoritesEvent());
                await Future.delayed(const Duration(milliseconds: 500));
              },
              child: GridView.builder(
                padding: const EdgeInsets.all(8),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.8,
                ),
                itemCount: state.favorites.length,
                itemBuilder: (context, index) {
                  final pokemon = state.favorites[index];
                  return PokemonCard(
                    pokemon: pokemon,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PokemonDetailPage(pokemonName: pokemon.name),
                        ),
                      );
                    },
                  );
                },
              ),
            );
          }

          return const Center(child: Text('Unknown state'));
        },
      ),
    );
  }
}
