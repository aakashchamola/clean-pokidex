import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../bloc/pokemon_detail/pokemon_detail_bloc.dart';
import '../bloc/pokemon_detail/pokemon_detail_event.dart';
import '../bloc/pokemon_detail/pokemon_detail_state.dart';
import '../widgets/loading_widget.dart';
import '../widgets/error_widget.dart';

/// Pokemon Detail Page showing detailed information
class PokemonDetailPage extends StatelessWidget {
  final String pokemonName;

  const PokemonDetailPage({super.key, required this.pokemonName});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<PokemonDetailBloc>()..add(GetPokemonDetailEvent(pokemonName)),
      child: PokemonDetailView(pokemonName: pokemonName),
    );
  }
}

class PokemonDetailView extends StatelessWidget {
  final String pokemonName;

  const PokemonDetailView({super.key, required this.pokemonName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(pokemonName.toUpperCase())),
      body: BlocBuilder<PokemonDetailBloc, PokemonDetailState>(
        builder: (context, state) {
          if (state is PokemonDetailLoading) {
            return const LoadingWidget(message: 'Loading details...');
          }

          if (state is PokemonDetailError) {
            return ErrorDisplay(
              message: state.message,
              onRetry: () {
                context.read<PokemonDetailBloc>().add(
                  GetPokemonDetailEvent(pokemonName),
                );
              },
            );
          }

          if (state is PokemonDetailLoaded) {
            final pokemon = state.pokemon;

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header with sprite
                  Container(
                    height: 250,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Theme.of(context).colorScheme.primaryContainer,
                          Theme.of(context).colorScheme.surface,
                        ],
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (pokemon.frontDefaultSprite != null)
                          Image.network(
                            pokemon.frontDefaultSprite!,
                            height: 150,
                            width: 150,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              Icons.image_not_supported,
                              size: 100,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withValues(alpha: 0.3),
                            ),
                          )
                        else
                          Icon(
                            Icons.catching_pokemon,
                            size: 100,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        const SizedBox(height: 16),
                        Text(
                          '#${pokemon.id.toString().padLeft(3, '0')}',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),

                  // Details Section
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Abilities Section
                        _buildSection(
                          context,
                          title: 'Abilities',
                          icon: Icons.flash_on,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: pokemon.abilities
                                .map(
                                  (ability) => Chip(
                                    label: Text(ability),
                                    backgroundColor: Theme.of(
                                      context,
                                    ).colorScheme.secondaryContainer,
                                  ),
                                )
                                .toList(),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Stats Section
                        _buildSection(
                          context,
                          title: 'Base Experience',
                          icon: Icons.star,
                          child: Row(
                            children: [
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: pokemon.baseExperience / 600,
                                  minHeight: 10,
                                  backgroundColor: Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerHighest,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Text(
                                '${pokemon.baseExperience}',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          return const Center(child: Text('Unknown state'));
        },
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    );
  }
}
