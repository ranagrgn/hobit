/// The signed-in user (User entity from the Milestone 1 data model).
class AppUser {
  const AppUser({required this.uid, required this.email, this.displayName});

  final String uid;
  final String email;
  final String? displayName;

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
