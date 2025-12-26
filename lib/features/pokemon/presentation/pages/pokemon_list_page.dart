import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../bloc/pokemon_list/pokemon_list_bloc.dart';
import '../bloc/pokemon_list/pokemon_list_event.dart';
import '../bloc/pokemon_list/pokemon_list_state.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/error_widget.dart';
import '../widgets/loading_widget.dart';
import '../widgets/pokemon_card.dart';
import 'favorites_page.dart';
import 'pokemon_detail_page.dart';

/// Pokemon List Page with infinite scroll and pull-to-refresh
class PokemonListPage extends StatelessWidget {
  const PokemonListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PokemonListBloc>()..add(const GetPokemonListEvent()),
      child: const PokemonListView(),
    );
  }
}

class PokemonListView extends StatefulWidget {
  const PokemonListView({super.key});

  @override
  State<PokemonListView> createState() => _PokemonListViewState();
}

class _PokemonListViewState extends State<PokemonListView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isBottom) {
      context.read<PokemonListBloc>().add(const LoadMorePokemonEvent());
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= (maxScroll * 0.9);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pokédex'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FavoritesPage()),
              );
            },
            tooltip: 'View Favorites',
          ),
        ],
      ),
      body: BlocBuilder<PokemonListBloc, PokemonListState>(
        builder: (context, state) {
          if (state is PokemonListLoading) {
            return const LoadingWidget(message: 'Loading Pokémon...');
          }

          if (state is PokemonListError) {
            return ErrorDisplay(
              message: state.message,
              onRetry: () {
                context.read<PokemonListBloc>().add(
                  const GetPokemonListEvent(),
                );
              },
            );
          }

          if (state is PokemonListLoaded) {
            if (state.pokemonList.isEmpty) {
              return const EmptyStateWidget();
            }

            return RefreshIndicator(
              onRefresh: () async {
                context.read<PokemonListBloc>().add(
                  const RefreshPokemonListEvent(),
                );
                // Wait for the refresh to complete
                await Future.delayed(const Duration(milliseconds: 500));
              },
              child: GridView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(8),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.8,
                ),
                itemCount: state.hasReachedMax
                    ? state.pokemonList.length
                    : state.pokemonList.length + 1,
                itemBuilder: (context, index) {
                  if (index >= state.pokemonList.length) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  final pokemon = state.pokemonList[index];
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

          if (state is PokemonListLoadingMore) {
            return RefreshIndicator(
              onRefresh: () async {
                context.read<PokemonListBloc>().add(
                  const RefreshPokemonListEvent(),
                );
                await Future.delayed(const Duration(milliseconds: 500));
              },
              child: GridView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(8),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.85,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: state.currentList.length + 1,
                itemBuilder: (context, index) {
                  if (index >= state.currentList.length) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  final pokemon = state.currentList[index];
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
