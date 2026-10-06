import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:amoraliv/core/appwrite/appwrite_service.dart';
import 'package:amoraliv/features/auth/data/auth_repository.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (MethodCall methodCall) async => '.',
  );

  test('Mock social feed returns realistic posts and stories in dev mode', () async {
    final svc = AppwriteService();
    final authRepo = AuthRepository(svc);
    final socialRepo = SocialRepository(svc);

    // Sign in to dev session
    await authRepo.signInWithPassword(
      email: 'dev@amoraliv.com',
      password: 'password123',
    );
    expect(AuthRepository.isDevSession, isTrue);

    // 1. Fetch Home Feed Snapshot
    final snapshot = await socialRepo.fetchHome();
    expect(snapshot.posts.isNotEmpty, isTrue);
    expect(snapshot.stories.isNotEmpty, isTrue);
    expect(snapshot.posts.length, greaterThanOrEqualTo(4));

    // 2. Verify post properties
    final firstPost = snapshot.posts.first;
    expect(firstPost.caption.isNotEmpty, isTrue);
    expect(firstPost.authorName.isNotEmpty, isTrue);
    expect(firstPost.imageFileId.startsWith('http'), isTrue);
    expect(socialRepo.postImageUrl(firstPost.imageFileId), firstPost.imageFileId);

    // 3. Verify story properties
    final firstStory = snapshot.stories.first;
    expect(firstStory.authorName.isNotEmpty, isTrue);
    expect(firstStory.items.isNotEmpty, isTrue);

    // 4. Test interactive mock like
    final toggled = await socialRepo.toggleLike(firstPost);
    expect(toggled.liked, !firstPost.liked);

    // 5. Test mock comments
    final comments = await socialRepo.fetchComments(firstPost.id);
    expect(comments.isNotEmpty, isTrue);
  });
}
