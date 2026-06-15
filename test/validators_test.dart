import 'package:flutter_test/flutter_test.dart';
import 'package:taskr/core/sanitizers/input_sanitizer.dart';
import 'package:taskr/core/validators/auth_validators.dart';
import 'package:taskr/core/validators/task_validators.dart';

void main() {
  group('TaskValidators', () {
    test('rejects empty and spaces-only title', () {
      expect(TaskValidators.title('').isValid, isFalse);
      expect(TaskValidators.title('   ').isValid, isFalse);
    });

    test('accepts valid title and description', () {
      expect(TaskValidators.title('Buy milk').isValid, isTrue);
      expect(TaskValidators.description('A short task description.').isValid, isTrue);
    });

    test('rejects dangerous script protocol', () {
      expect(TaskValidators.title("javascript('test')").isValid, isFalse);
      expect(TaskValidators.description('<script>alert(1)</script>').isValid,
          isFalse);
    });
  });

  group('InputSanitizer', () {
    test('trims and compacts excessive whitespace', () {
      expect(InputSanitizer.sanitize('  hello    world  '), 'hello world');
    });

    test('removes hidden control characters and html tags', () {
      expect(InputSanitizer.sanitize('Hi\x00 <b>there</b>'), 'Hi there');
    });
  });

  group('AuthValidators', () {
    test('normalizes valid email', () {
      expect(AuthValidators.normalizeEmail(' Student@Gmail.COM '),
          'student@gmail.com');
      expect(AuthValidators.email('student@gmail.com').isValid, isTrue);
    });

    test('rejects invalid email examples', () {
      expect(AuthValidators.email('student@gmail').isValid, isFalse);
      expect(AuthValidators.email('@gmail.com').isValid, isFalse);
    });

    test('validates strong password checklist', () {
      final weak = AuthValidators.password('password');
      expect(weak.isValid, isFalse);
      expect(weak.hasNumber, isFalse);
      expect(weak.hasSpecial, isFalse);

      final strong = AuthValidators.password('Password1!');
      expect(strong.isValid, isTrue);
    });

    test('validates password confirmation', () {
      expect(AuthValidators.confirmPassword('Password1!', 'Password1!').isValid,
          isTrue);
      expect(AuthValidators.confirmPassword('Password1!', 'Password2!').isValid,
          isFalse);
    });
  });
}
