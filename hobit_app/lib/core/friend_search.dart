/// Pure text rules for finding friends (no Firebase, easy to test).
class FriendSearch {
  FriendSearch._();

  /// Shortest text that starts a search.
  static const minQuery = 2;
  static const _maxPrefix = 15;
  static const _maxKeys = 60;

  static const _turkish = {
    'ı': 'i', 'İ': 'i', 'I': 'i', 'ş': 's', 'Ş': 's', 'ğ': 'g', 'Ğ': 'g', //
    'ü': 'u', 'Ü': 'u', 'ö': 'o', 'Ö': 'o', 'ç': 'c', 'Ç': 'c',
  };

  /// Lower case without Turkish letters, so "Gür", "GUR" and "gur" all match.
  static String normalize(String text) => text
      .split('')
      .map((c) => _turkish[c] ?? c)
      .join()
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');

  /// Beginnings of each word and of the full name. They are stored with the
  /// profile because Firestore cannot search inside a text.
  static List<String> keysFor(String name) {
    final full = normalize(name);
    final keys = <String>{};
    for (final word in [full, ...full.split(' ')]) {
      for (var n = minQuery; n <= word.length && n <= _maxPrefix; n++) {
        keys.add(word.substring(0, n));
      }
    }
    return keys.take(_maxKeys).toList();
  }

  /// The stored key that matches what the user typed.
  static String keyOf(String query) {
    final q = normalize(query);
    return q.length <= _maxPrefix ? q : q.substring(0, _maxPrefix).trim();
  }

  static bool isEmail(String text) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text.trim());

  static String cleanNickname(String text) =>
      normalize(text).replaceFirst(RegExp(r'^@'), '');

  /// Error text for a nickname, or null when it is fine.
  static String? nicknameProblem(String text) {
    final n = cleanNickname(text);
    if (n.length < 3 || n.length > 20) return 'Use 3 to 20 characters.';
    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(n)) {
      return 'Use only letters, numbers and _';
    }
    return null;
  }
}
