import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/injector.dart';
import '../data/wallet_repository.dart';

final walletRepositoryProvider =
    Provider<WalletRepository>((_) => sl<WalletRepository>());

/// Bottom-nav index in [HomeShell] (Feed=0, Live=1, Chat=2, Profile=3).
final homeTabIndexProvider = StateProvider<int>((ref) => 0);

/// When true, [HomeShell] pushes the wallet screen (wallet is no longer a tab).
final pendingWalletOpenProvider = StateProvider<bool>((ref) => false);

/// Bumped whenever wallet balances / pay-in history should reload.
final walletRefreshTickProvider = StateProvider<int>((ref) => 0);

/// Lets PushService (non-Riverpod) ask the wallet UI to reload.
class WalletRefreshBridge {
  static void Function()? _bump;

  static void attach(void Function() bump) => _bump = bump;
  static void detach() => _bump = null;
  static void bump() => _bump?.call();
}
