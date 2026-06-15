import '../sanitizers/input_sanitizer.dart';

class ValidationResult {
  const ValidationResult.valid(this.message)
      : isValid = true,
        error = null;

  const ValidationResult.invalid(this.error)
      : isValid = false,
        message = null;

  final bool isValid;
  final String? message;
  final String? error;
}

class TaskValidators {
  const TaskValidators._();

  static const minTitleLength = 3;
  static const maxTitleLength = 100;
  static const maxDescriptionLength = 2000;

  static ValidationResult title(String value) {
    if (InputSanitizer.containsBlockedPattern(value)) {
      return const ValidationResult.invalid('Title contains unsafe text.');
    }
    final sanitized = InputSanitizer.sanitize(value);
    if (sanitized.isEmpty) {
      return const ValidationResult.invalid('Title required.');
    }
    if (sanitized.length < minTitleLength) {
      return const ValidationResult.invalid('Title too short (min 3 chars).');
    }
    if (sanitized.length > maxTitleLength) {
      return const ValidationResult.invalid('Title too long (max 100 chars).');
    }
    return const ValidationResult.valid('Valid title.');
  }

  static ValidationResult description(String value) {
    if (InputSanitizer.containsBlockedPattern(value)) {
      return const ValidationResult.invalid('Description contains unsafe text.');
    }
    final sanitized = InputSanitizer.sanitize(value);
    if (sanitized.length > maxDescriptionLength) {
      return const ValidationResult.invalid('Description too long (max 2000 chars).');
    }
    return const ValidationResult.valid('Description is valid.');
  }

  static bool canSave({required String title, required String description}) {
    return TaskValidators.title(title).isValid &&
        TaskValidators.description(description).isValid;
  }
}
