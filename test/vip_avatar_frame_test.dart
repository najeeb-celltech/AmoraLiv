import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:amoraliv/core/widgets/current_user_avatar.dart';
import 'package:amoraliv/features/profile/data/profile_providers.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';
import 'package:amoraliv/features/profile/data/vip_tier_service.dart';
import 'package:amoraliv/features/profile/presentation/account_settings_screen.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/wallet/data/wallet_repository.dart';
import 'package:amoraliv/features/wallet/presentation/wallet_providers.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeProfileRepository extends Fake implements ProfileRepository {
  _FakeProfileRepository(this._doc);

  final models.Document? _doc;
  final List<void Function(models.Document?)> _listeners = [];

  @override
  models.Document? peekMine() => _doc;

  @override
  Future<models.Document?> loadMyProfile({bool force = false}) async => _doc;

  @override
  void addListener(void Function(models.Document?) listener) {
    if (!_listeners.contains(listener)) _listeners.add(listener);
  }

  @override
  void removeListener(void Function(models.Document?) listener) {
    _listeners.remove(listener);
  }
}

class _FakeSocialRepository extends Fake implements SocialRepository {
  @override
  String avatarUrl(String? fileId) => '';
}

class _FakeWalletRepository extends Fake implements WalletRepository {
  _FakeWalletRepository(this._state);

  final WalletState _state;

  @override
  Future<WalletState> loadWallet() async => _state;
}

models.Document _makeProfile({
  String avatarFileId = 'assets/images/koala_profile_cover.jpg',
  Map<String, dynamic> extra = const {},
}) {
  return models.Document.fromMap({
    r'$id': 'doc_1',
    r'$collectionId': 'users',
    r'$databaseId': 'db',
    r'$createdAt': '2026-01-01T00:00:00.000Z',
    r'$updatedAt': '2026-01-01T00:00:00.000Z',
    r'$permissions': <String>[],
    'authId': 'user_1',
    'displayName': 'Test User',
    'username': 'test_user',
    'avatarFileId': avatarFileId,
    ...extra,
  });
}

List<String> _renderedAssetNames(WidgetTester tester) {
  return tester
      .widgetList<Image>(find.byType(Image))
      .map((img) => img.image)
      .whereType<AssetImage>()
      .map((asset) => asset.assetName)
      .toList();
}

void main() {
  setUp(() async {
    await sl.reset();
    sl.registerSingleton<SocialRepository>(_FakeSocialRepository());
  });

  tearDown(() async {
    await sl.reset();
  });

  group('VIP Tier & Avatar Frame Resolution', () {
    test('VipTierType.fromCoins maps all 7 VIP tier coin thresholds accurately', () {
      expect(VipTierType.fromCoins(0), VipTierType.rookie);
      expect(VipTierType.fromCoins(9999), VipTierType.rookie);
      expect(VipTierType.fromCoins(10000), VipTierType.bronze);
      expect(VipTierType.fromCoins(49999), VipTierType.bronze);
      expect(VipTierType.fromCoins(50000), VipTierType.silver);
      expect(VipTierType.fromCoins(149999), VipTierType.silver);
      expect(VipTierType.fromCoins(150000), VipTierType.royalGold);
      expect(VipTierType.fromCoins(499999), VipTierType.royalGold);
      expect(VipTierType.fromCoins(500000), VipTierType.imperialPlatinum);
      expect(VipTierType.fromCoins(1499999), VipTierType.imperialPlatinum);
      expect(VipTierType.fromCoins(1500000), VipTierType.diamond);
      expect(VipTierType.fromCoins(4999999), VipTierType.diamond);
      expect(VipTierType.fromCoins(5000000), VipTierType.amoraBlack);
      expect(VipTierType.fromCoins(9999999), VipTierType.amoraBlack);
    });

    test('VipTierResolver supports explicit backend fields and wallet priority across all tiers', () {
      // Backend explicit profile tier promotes even if coinBalance is 0
      expect(
        VipTierResolver.resolve(
          profileData: const {'vipTier': 'bronze'},
          wallet: WalletState(
            coinBalance: 0,
            earningsCoins: 0,
            lifetimeSpent: 0,
            lifetimeEarned: 0,
          ),
        ),
        VipTierType.bronze,
      );

      // Wallet document vipTier takes priority
      expect(
        VipTierResolver.resolve(
          wallet: WalletState(
            coinBalance: 0,
            earningsCoins: 0,
            lifetimeSpent: 0,
            lifetimeEarned: 0,
            vipTier: 'Bronze',
          ),
        ),
        VipTierType.bronze,
      );

      // Numeric backend tier levels work cleanly (0..6)
      for (final tier in VipTierType.values) {
        expect(
          VipTierResolver.resolve(
            profileData: {'vip_level': tier.index},
          ),
          tier,
        );
      }

      // String aliases for the 5 newly uploaded tiers
      expect(VipTierResolver.resolve(profileData: const {'vipTier': 'silver'}), VipTierType.silver);
      expect(VipTierResolver.resolve(profileData: const {'vip_tier': 'royal_gold'}), VipTierType.royalGold);
      expect(VipTierResolver.resolve(profileData: const {'vipStatus': 'Royal Gold'}), VipTierType.royalGold);
      expect(VipTierResolver.resolve(profileData: const {'vip_status': 'imperial_platinum'}), VipTierType.imperialPlatinum);
      expect(VipTierResolver.resolve(profileData: const {'tier': 'diamond'}), VipTierType.diamond);
      expect(VipTierResolver.resolve(profileData: const {'vipTier': 'amora_black'}), VipTierType.amoraBlack);
      expect(VipTierResolver.resolve(profileData: const {'vipTier': 'Amora Black'}), VipTierType.amoraBlack);

      // Threshold fallback from wallet.coinBalance
      expect(
        VipTierResolver.resolve(
          wallet: WalletState(
            coinBalance: 12500,
            earningsCoins: 0,
            lifetimeSpent: 0,
            lifetimeEarned: 0,
          ),
        ),
        VipTierType.bronze,
      );
      expect(
        VipTierResolver.resolve(
          wallet: WalletState(
            coinBalance: 650000,
            earningsCoins: 0,
            lifetimeSpent: 0,
            lifetimeEarned: 0,
          ),
        ),
        VipTierType.imperialPlatinum,
      );
    });

    test('VipAvatarFrameSpec scales all 7 tier frames & inner avatars responsively without overflow', () {
      final assetPaths = <String>{};

      for (final tier in VipTierType.values) {
        final spec = VipAvatarFrameSpec.forTier(tier);
        assetPaths.add(spec.assetPath);

        final header = spec.layoutFor(38, maxHeight: 44);
        expect(header.frameHeight, lessThanOrEqualTo(44.0), reason: '${tier.name} header height');
        expect(header.avatarLeft, greaterThan(0), reason: '${tier.name} avatarLeft');
        expect(header.avatarTop, greaterThan(0), reason: '${tier.name} avatarTop');
        expect(
          header.avatarLeft + header.avatarWidth,
          lessThan(header.frameWidth),
          reason: '${tier.name} avatar right edge inside frame',
        );
        expect(
          header.avatarTop + header.avatarHeight,
          lessThan(header.frameHeight),
          reason: '${tier.name} avatar bottom edge inside frame',
        );

        // Tightly bounded constraints clamp proportionally while preserving centering
        final tight = spec.layoutFor(120, maxWidth: 40, maxHeight: 40);
        expect(tight.frameWidth, lessThanOrEqualTo(40.0), reason: '${tier.name} tight width');
        expect(tight.frameHeight, lessThanOrEqualTo(40.0), reason: '${tier.name} tight height');
        expect(tight.avatarWidth, lessThan(tight.frameWidth), reason: '${tier.name} tight avatarW');
        expect(tight.avatarHeight, lessThan(tight.frameHeight), reason: '${tier.name} tight avatarH');

        // Profile card scale (size: 68) keeps avatar aperture strictly within frame bounds
        final profileCard = spec.layoutFor(68);
        expect(profileCard.avatarLeft, greaterThan(0));
        expect(profileCard.avatarTop, greaterThan(0));
        expect(profileCard.avatarLeft + profileCard.avatarWidth, lessThan(profileCard.frameWidth));
        expect(profileCard.avatarTop + profileCard.avatarHeight, lessThan(profileCard.frameHeight));
      }

      // Every single VIP tier maps to its own unique frame PNG asset
      expect(assetPaths.length, VipTierType.values.length);
    });
  });

  group('CurrentUserAvatar & AccountSettingsScreen Bronze Frame', () {
    testWidgets('shows Rookie frame below 10,000 coins and switches to Bronze at 10,000+ coins', (tester) async {
      final profile = _makeProfile(avatarFileId: 'assets/images/creator_alice.png');
      sl.registerSingleton<ProfileRepository>(_FakeProfileRepository(profile));

      // 1) < 10,000 coins -> Rookie frame + user avatar inside ClipOval
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            walletRepositoryProvider.overrideWithValue(
              _FakeWalletRepository(
                WalletState(
                  coinBalance: 2500,
                  earningsCoins: 0,
                  lifetimeSpent: 0,
                  lifetimeEarned: 0,
                ),
              ),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Center(child: CurrentUserAvatar(showBadge: true)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      var assets = _renderedAssetNames(tester);
      expect(assets, contains('assets/images/vip_avatar_frame_rookie.png'));
      expect(assets, contains('assets/images/creator_alice.png'));
      expect(assets, isNot(contains('assets/images/vip_avatar_frame_bronze.png')));

      // 2) >= 10,000 coins -> Bronze frame with user profile image inside it
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('bronze_wallet'),
          overrides: [
            walletRepositoryProvider.overrideWithValue(
              _FakeWalletRepository(
                WalletState(
                  coinBalance: 10000,
                  earningsCoins: 0,
                  lifetimeSpent: 0,
                  lifetimeEarned: 0,
                ),
              ),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Center(child: CurrentUserAvatar(showBadge: true)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      assets = _renderedAssetNames(tester);
      expect(assets, contains('assets/images/vip_avatar_frame_bronze.png'));
      expect(assets, contains('assets/images/creator_alice.png'));
      expect(assets, isNot(contains('assets/images/vip_avatar_frame_rookie.png')));
      expect(find.byType(ClipOval), findsOneWidget);
    });

    testWidgets('backend explicit vipTier field promotes CurrentUserAvatar and AccountSettingsScreen to Bronze', (tester) async {
      final bronzeProfile = _makeProfile(
        avatarFileId: 'assets/images/creator_bob.png',
        extra: const {'vipTier': 'bronze'},
      );
      sl.registerSingleton<ProfileRepository>(_FakeProfileRepository(bronzeProfile));

      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            myProfileProvider.overrideWith(
              (ref) => MyProfileNotifier()..setProfile(bronzeProfile),
            ),
            walletRepositoryProvider.overrideWithValue(
              _FakeWalletRepository(
                WalletState(
                  coinBalance: 0,
                  earningsCoins: 0,
                  lifetimeSpent: 0,
                  lifetimeEarned: 0,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: buildLightTheme(),
            home: AccountSettingsScreen(profile: bronzeProfile),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final assets = _renderedAssetNames(tester);
      expect(assets, contains('assets/images/vip_avatar_frame_bronze.png'));
      expect(assets, contains('assets/images/creator_bob.png'));
      expect(assets, isNot(contains('assets/images/vip_avatar_frame_rookie.png')));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'renders dedicated avatar frame PNG with user profile image for Silver, Royal Gold, Imperial Platinum, Diamond, and Amora Black',
      (tester) async {
        const cases = <({
          VipTierType tier,
          int coins,
          String expectedFrameAsset,
        })>[
          (
            tier: VipTierType.silver,
            coins: 50000,
            expectedFrameAsset: 'assets/images/vip_avatar_frame_silver.png',
          ),
          (
            tier: VipTierType.royalGold,
            coins: 150000,
            expectedFrameAsset: 'assets/images/vip_avatar_frame_royal_gold.png',
          ),
          (
            tier: VipTierType.imperialPlatinum,
            coins: 500000,
            expectedFrameAsset: 'assets/images/vip_avatar_frame_imperial_platinum.png',
          ),
          (
            tier: VipTierType.diamond,
            coins: 1500000,
            expectedFrameAsset: 'assets/images/vip_avatar_frame_diamond.png',
          ),
          (
            tier: VipTierType.amoraBlack,
            coins: 5000000,
            expectedFrameAsset: 'assets/images/vip_avatar_frame_amora_black.png',
          ),
        ];

        final profile = _makeProfile(avatarFileId: 'assets/images/koala_profile_cover.jpg');
        sl.registerSingleton<ProfileRepository>(_FakeProfileRepository(profile));

        for (final entry in cases) {
          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey('tier_${entry.tier.name}'),
              overrides: [
                walletRepositoryProvider.overrideWithValue(
                  _FakeWalletRepository(
                    WalletState(
                      coinBalance: entry.coins,
                      earningsCoins: 0,
                      lifetimeSpent: 0,
                      lifetimeEarned: 0,
                    ),
                  ),
                ),
              ],
              child: const MaterialApp(
                home: Scaffold(
                  body: Center(
                    child: SizedBox(
                      height: 44,
                      child: CurrentUserAvatar(showBadge: true),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final assets = _renderedAssetNames(tester);
          expect(
            assets,
            contains(entry.expectedFrameAsset),
            reason: '${entry.tier.name} should render ${entry.expectedFrameAsset}',
          );
          expect(
            assets,
            contains('assets/images/koala_profile_cover.jpg'),
            reason: '${entry.tier.name} should render user profile photo inside frame',
          );
          expect(find.byType(ClipOval), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'AccountSettingsScreen renders widest Amora Black backend frame at 360px phone width without overflow',
      (tester) async {
        final amoraProfile = _makeProfile(
          avatarFileId: 'assets/images/creator_alice.png',
          extra: const {'vipTier': 'amora_black'},
        );
        sl.registerSingleton<ProfileRepository>(_FakeProfileRepository(amoraProfile));

        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              myProfileProvider.overrideWith(
                (ref) => MyProfileNotifier()..setProfile(amoraProfile),
              ),
              walletRepositoryProvider.overrideWithValue(
                _FakeWalletRepository(
                  WalletState(
                    coinBalance: 0,
                    earningsCoins: 0,
                    lifetimeSpent: 0,
                    lifetimeEarned: 0,
                  ),
                ),
              ),
            ],
            child: MaterialApp(
              theme: buildDarkTheme(),
              home: AccountSettingsScreen(profile: amoraProfile),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final assets = _renderedAssetNames(tester);
        expect(assets, contains('assets/images/vip_avatar_frame_amora_black.png'));
        expect(assets, contains('assets/images/creator_alice.png'));
        expect(find.byType(ClipOval), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AccountSettingsScreen renders widest Diamond frame at 360px phone width in Light Mode without overflow',
      (tester) async {
        final diamondProfile = _makeProfile(
          avatarFileId: 'assets/images/creator_bob.png',
          extra: const {'vipTier': 'diamond'},
        );
        sl.registerSingleton<ProfileRepository>(_FakeProfileRepository(diamondProfile));

        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              myProfileProvider.overrideWith(
                (ref) => MyProfileNotifier()..setProfile(diamondProfile),
              ),
              walletRepositoryProvider.overrideWithValue(
                _FakeWalletRepository(
                  WalletState(
                    coinBalance: 0,
                    earningsCoins: 0,
                    lifetimeSpent: 0,
                    lifetimeEarned: 0,
                  ),
                ),
              ),
            ],
            child: MaterialApp(
              theme: buildLightTheme(),
              home: AccountSettingsScreen(profile: diamondProfile),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final assets = _renderedAssetNames(tester);
        expect(assets, contains('assets/images/vip_avatar_frame_diamond.png'));
        expect(assets, contains('assets/images/creator_bob.png'));
        expect(find.byType(ClipOval), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CurrentUserAvatar respects wallet.vipTier priority over stale profile vipTier',
      (tester) async {
        final staleProfile = _makeProfile(
          avatarFileId: 'assets/images/koala_profile_cover.jpg',
          extra: const {'vipTier': 'bronze'},
        );
        sl.registerSingleton<ProfileRepository>(_FakeProfileRepository(staleProfile));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              myProfileProvider.overrideWith(
                (ref) => MyProfileNotifier()..setProfile(staleProfile),
              ),
              walletRepositoryProvider.overrideWithValue(
                _FakeWalletRepository(
                  WalletState(
                    coinBalance: 0,
                    earningsCoins: 0,
                    lifetimeSpent: 0,
                    lifetimeEarned: 0,
                    vipTier: 'diamond',
                  ),
                ),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    height: 44,
                    child: CurrentUserAvatar(showBadge: true),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final assets = _renderedAssetNames(tester);
        expect(assets, contains('assets/images/vip_avatar_frame_diamond.png'));
        expect(assets, isNot(contains('assets/images/vip_avatar_frame_bronze.png')));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'VipFramedAvatar.fromUserData fits any user photo cleanly across all 7 tiers and tight/large sizes',
      (tester) async {
        for (final tier in VipTierType.values) {
          final expectedFrame = VipAvatarFrameSpec.forTier(tier).assetPath;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 44,
                        child: VipFramedAvatar.fromUserData(
                          rawAvatar: 'assets/images/creator_alice.png',
                          userData: {'vipTier': tier.displayName},
                          size: 38,
                        ),
                      ),
                      const SizedBox(height: 12),
                      VipFramedAvatar(
                        rawAvatar: 'assets/images/koala_profile_cover.jpg',
                        vipTier: tier,
                        size: 96,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final assets = _renderedAssetNames(tester);
          expect(
            assets.where((a) => a == expectedFrame).length,
            2,
            reason: '${tier.name} should render $expectedFrame at both 38 and 96 sizes',
          );
          expect(find.byType(ClipOval), findsNWidgets(2));
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
