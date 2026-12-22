/// Another hobit user, as shown in the friend search.
class Friend {
  const Friend({required this.uid, required this.name, this.nickname});

  final String uid;
  final String name;

  /// Unique nickname without the "@", or null when not chosen yet.
  final String? nickname;

  String get handle => nickname == null ? '' : '@$nickname';
}
