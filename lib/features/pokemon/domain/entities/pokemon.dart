import 'package:equatable/equatable.dart';

/// Pokemon Entity - Pure business object
/// No JSON parsing logic here (that's in the Model)
class Pokemon extends Equatable {
  final int id;
  final String name;
  final List<String> abilities;
  final int baseExperience;
  final String? frontDefaultSprite;

  const Pokemon({
    required this.id,
    required this.name,
    required this.abilities,
    required this.baseExperience,
    this.frontDefaultSprite,
  });

  @override
  List<Object?> get props => [
    id,
    name,
    abilities,
    baseExperience,
    frontDefaultSprite,
  ];
}
