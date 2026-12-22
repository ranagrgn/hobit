/// Password rules for new accounts (no Firebase, easy to test).
///
/// They only apply when an account is created, so people who registered
/// earlier with a shorter password can still log in.
enum PasswordRule {
  length('At least 8 characters'),
  letter('A letter'),
  number('A number');

  const PasswordRule(this.label);

  final String label;

  bool isMet(String password) => switch (this) {
        PasswordRule.length => password.length >= 8,
        PasswordRule.letter => RegExp(r'\p{L}', unicode: true).hasMatch(password),
        PasswordRule.number => RegExp(r'\d').hasMatch(password),
      };

  static bool allMet(String password) => values.every((r) => r.isMet(password));
}
