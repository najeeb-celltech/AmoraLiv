import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/injector.dart';
import '../data/nearby_repository.dart';

final nearbyRepositoryProvider = Provider<NearbyRepository>((_) => sl<NearbyRepository>());
