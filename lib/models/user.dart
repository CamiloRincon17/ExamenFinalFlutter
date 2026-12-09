class User {
  final String name;
  final String email;
  final String avatarUrl;

  const User({
    required this.name,
    required this.email,
    this.avatarUrl = 'https://i.pravatar.cc/150?img=12',
  });
}
