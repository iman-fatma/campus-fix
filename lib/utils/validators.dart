/// One rule in the live password checklist.
class PasswordCheck {
  final String label;
  final bool passed;
  const PasswordCheck(this.label, this.passed);
}

class PasswordRules {
  static const int minLength = 8;

  static bool hasMinLength(String p) => p.length >= minLength;
  static bool hasUppercase(String p) => RegExp(r'[A-Z]').hasMatch(p);
  static bool hasNumber(String p) => RegExp(r'\d').hasMatch(p);
  static bool hasSpecial(String p) => RegExp(r'[^A-Za-z0-9\s]').hasMatch(p);

  /// For the checklist under the password field.
  static List<PasswordCheck> checks(String p) => [
    PasswordCheck('At least $minLength characters', hasMinLength(p)),
    PasswordCheck('One capital letter (A-Z)', hasUppercase(p)),
    PasswordCheck('One number (0-9)', hasNumber(p)),
    PasswordCheck('One special character (!@#\$%...)', hasSpecial(p)),
  ];

  /// Returns an error message, or null if the password is strong enough.
  static String? validate(String? password) {
    final p = password ?? '';
    if (p.isEmpty) return 'Please enter a password';
    if (!hasMinLength(p)) return 'Use at least $minLength characters';
    if (!hasUppercase(p)) return 'Add at least one capital letter';
    if (!hasNumber(p)) return 'Add at least one number';
    if (!hasSpecial(p)) return 'Add at least one special character';
    return null;
  }
}

class NameRules {
  /// Trim and collapse repeated spaces.
  static String clean(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// The document ID used in the usernames collection.
  /// "Iman  Fatima " -> "iman_fatima"
  static String keyOf(String s) => clean(s).toLowerCase().replaceAll(' ', '_');

  /// Returns an error message, or null if the name format is fine.
  static String? validate(String? name) {
    final v = clean(name ?? '');
    if (v.isEmpty) return 'Please enter your full name';
    if (v.length < 3) return 'Name must be at least 3 characters';
    if (v.length > 40) return 'Name must be 40 characters or fewer';
    if (!RegExp(r"^\p{L}[\p{L} .'\-]*$", unicode: true).hasMatch(v)) {
      return 'Use letters, spaces, dots, hyphens or apostrophes only';
    }
    return null;
  }
}