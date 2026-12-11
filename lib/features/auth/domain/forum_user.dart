class ForumUser {
  final String id;
  final String username;
  final bool isAdmin;
  final bool isVerifiedAgu;

  const ForumUser({
    required this.id,
    required this.username,
    this.isAdmin = false,
    this.isVerifiedAgu = false,
  });

  static const ForumUser signedOut = ForumUser(id: '', username: '');

  /// Ownership check used for delete/report permissions.
  /// Prefers the stable author id (Supabase user UUID); falls back to the
  /// display name for legacy local data that has no author id.
  bool owns({required String authorId, required String authorName}) {
    if (authorId.isNotEmpty) return authorId == id;
    return authorName == username;
  }
}
