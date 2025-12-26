// Base class for all use cases
// Type = return type, Params = parameters needed
// ignore_for_file: avoid_types_as_parameter_names

abstract class UseCase<Type, Params> {
  Future<Type> call(Params params);
}

// For use cases that need no parameters
class NoParams {}
