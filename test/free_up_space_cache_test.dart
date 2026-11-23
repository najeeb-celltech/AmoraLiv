import 'dart:io';

import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/profile/data/app_cache_service.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';
import 'package:amoraliv/features/profile/presentation/settings_screen.dart';

class _FakeProfileRepo extends Fake implements ProfileRepository {
  final models.Document? _doc;
  _FakeProfileRepo(this._doc);

  @override
  models.Document? peekMine() => _doc;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempRoot;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    tempRoot = await Directory.systemTemp.createTemp('amoraliv_cache_test_');
    AppCacheService.cacheDirectoriesOverride = () async => [tempRoot];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.amoraliv.app/pip'),
      (call) async => true,
    );
  });

  tearDown(() async {
    AppCacheService.cacheDirectoriesOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.amoraliv.app/pip'),
      null,
    );
    await sl.reset();
    if (await tempRoot.exists()) {
      await tempRoot.delete(recursive: true);
    }
  });

  test('AppCacheService.formatBytes formats sizes cleanly', () {
    expect(AppCacheService.formatBytes(0), '0 MB');
    expect(AppCacheService.formatBytes(512), '512 B');
    expect(AppCacheService.formatBytes(2048), '2.0 KB');
    expect(AppCacheService.formatBytes(5 * 1024 * 1024), '5.00 MB');
    expect(AppCacheService.formatBytes(2 * 1024 * 1024 * 1024), '2.00 GB');
  });

  test('AppCacheService measures and deletes nested cache files while preserving root dir & user avatar', () async {
    final nestedDir = Directory('${tempRoot.path}${Platform.pathSeparator}libCachedImageData');
    await nestedDir.create(recursive: true);

    final cachedFile1 = File('${tempRoot.path}${Platform.pathSeparator}temp_video.bin');
    final cachedFile2 = File('${nestedDir.path}${Platform.pathSeparator}img_01.jpg');
    final userAvatarFile = File('${tempRoot.path}${Platform.pathSeparator}my_cropped_avatar.jpg');

    await cachedFile1.writeAsBytes(List<int>.filled(4096, 1));
    await cachedFile2.writeAsBytes(List<int>.filled(8192, 2));
    await userAvatarFile.writeAsBytes(List<int>.filled(1024, 3));

    // Register user's local profile avatar pointing to userAvatarFile
    await sl.reset();
    final myDoc = models.Document.fromMap({
      r'$id': 'me_doc',
      r'$collectionId': 'users',
      r'$databaseId': 'db',
      r'$createdAt': DateTime.now().toIso8601String(),
      r'$updatedAt': DateTime.now().toIso8601String(),
      r'$permissions': <String>[],
      'avatarFileId': userAvatarFile.path,
    });
    sl.registerSingleton<ProfileRepository>(_FakeProfileRepo(myDoc));

    // Also include duplicate & nested directory entries to verify deduplication
    AppCacheService.cacheDirectoriesOverride = () async => [
          tempRoot,
          tempRoot,
          nestedDir,
        ];

    final beforeBytes = await AppCacheService.getCacheSizeBytes();
    // Should equal 4096 + 8192 = 12288 (excluding the 1024-byte preserved avatar)
    expect(beforeBytes, equals(12288));

    final result = await AppCacheService.clearAppCache();
    expect(result.previousBytes, equals(12288));
    expect(result.remainingBytes, equals(0));
    expect(result.freedBytes, equals(12288));

    // Root cache dir still exists, cache files & nested dir deleted, user avatar preserved!
    expect(await tempRoot.exists(), isTrue);
    expect(await cachedFile1.exists(), isFalse);
    expect(await cachedFile2.exists(), isFalse);
    expect(await nestedDir.exists(), isFalse);
    expect(await userAvatarFile.exists(), isTrue);
  });

  testWidgets('General SettingsScreen Free Up Space displays real cache size and deletes cache on tap', (tester) async {
    final cacheSubDir = Directory('${tempRoot.path}${Platform.pathSeparator}images');
    cacheSubDir.createSync(recursive: true);
    final cacheFile = File('${cacheSubDir.path}${Platform.pathSeparator}cached_banner.jpg');
    cacheFile.writeAsBytesSync(List<int>.filled(2 * 1024 * 1024, 7)); // 2.00 MB

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: SettingsScreen(),
        ),
      ),
    );
    for (int i = 0; i < 8; i++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pumpAndSettle();

    expect(find.text('General'), findsOneWidget);
    expect(find.text('Free Up Space'), findsOneWidget);
    expect(find.text('Clearable space: 2.00 MB'), findsOneWidget);

    // Tap Free Up Space -> deletes real cache files on disk
    await tester.tap(find.text('Free Up Space'));
    for (int i = 0; i < 30 && find.text('Cleared').evaluate().isEmpty; i++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
    }
    await tester.pumpAndSettle();

    expect(find.text('Cleared'), findsOneWidget);
    expect(cacheFile.existsSync(), isFalse);
    expect(cacheSubDir.existsSync(), isFalse);
    expect(tempRoot.existsSync(), isTrue);
    expect(tester.takeException(), isNull);
  });
}
