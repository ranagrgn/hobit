/// The signed-in user (User entity from the Milestone 1 data model).
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.emailVerified = true,
    this.hasPassword = false,
  });

  final String uid;
  final String email;
  final String? displayName;

  /// False until the link in the verification email has been opened.
  final bool emailVerified;

  /// False for people who only sign in with Google.
  final bool hasPassword;

  String get name {
    if (displayName != null && displayName!.trim().isNotEmpty) {
      return displayName!.trim();
    }
    final local = email.split('@').first;
    return local.isEmpty ? 'hobit user' : local;
  }

  Map<String, dynamic> toFirestore() => {
        'email': email,
        'displayName': displayName,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      };
}
