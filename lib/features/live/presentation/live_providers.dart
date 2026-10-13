import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/injector.dart';
import '../data/live_repository.dart';

final liveRepositoryProvider =
    Provider<LiveRepository>((_) => sl<LiveRepository>());

/// Synchronized diamond counts across screens (Home screen thumbnail, Live Room creator badge, etc.)
final roomDiamondsMapProvider = StateProvider<Map<String, int>>((ref) => {});
