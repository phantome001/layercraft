final RegExp _snakeCase = RegExp(r'^[a-z][a-z0-9]*(?:_[a-z0-9]+)*$');

/// Validates a Dart package, feature or component name.
String requireSnakeCase(String value, String label) {
  if (!_snakeCase.hasMatch(value)) {
    throw FormatException(
      '$label must be lower snake_case, for example "user_profile".',
    );
  }
  return value;
}

/// Converts a validated snake_case name to PascalCase.
String pascalCase(String value) => value
    .split('_')
    .map((part) => part[0].toUpperCase() + part.substring(1))
    .join();
