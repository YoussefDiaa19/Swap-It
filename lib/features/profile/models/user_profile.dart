/// The signed-in user's public profile.
///
/// Field names mirror what the Supabase `profiles` table will likely hold,
/// so swapping the mock for real data should only need a `fromJson`.
class UserProfile {
  final String fullName;
  final String username; // without "@"
  final String email;
  final String? avatarUrl;
  final String location;
  final String memberSince;
  final String bio;
  final int swapsCompleted;
  final double rating;
  final int reviewsCount;
  final bool isVerified;
  final int trustLevel;

  const UserProfile({
    required this.fullName,
    required this.username,
    required this.email,
    this.avatarUrl,
    required this.location,
    required this.memberSince,
    required this.bio,
    this.swapsCompleted = 0,
    this.rating = 0,
    this.reviewsCount = 0,
    this.isVerified = false,
    this.trustLevel = 1,
  });

  UserProfile copyWith({
    String? fullName,
    String? username,
    String? email,
    String? avatarUrl,
    String? location,
    String? bio,
  }) {
    return UserProfile(
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      location: location ?? this.location,
      memberSince: memberSince,
      bio: bio ?? this.bio,
      swapsCompleted: swapsCompleted,
      rating: rating,
      reviewsCount: reviewsCount,
      isVerified: isVerified,
      trustLevel: trustLevel,
    );
  }
}

/// Mock signed-in user (replaced by the Supabase session later).
const UserProfile mockCurrentUser = UserProfile(
  fullName: 'Alex Morgan',
  username: 'alex_trades',
  email: 'alex.morgan@swapit.com',
  avatarUrl:
      'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
  location: 'Brooklyn, NY',
  memberSince: 'Member 2022',
  bio:
      'Collector of analog rangefinders, minimalist mechanical objects, and archive Japanese menswear. Open to balanced trades & camera gear.',
  swapsCompleted: 42,
  rating: 5.0,
  reviewsCount: 24,
  isVerified: true,
  trustLevel: 3,
);
