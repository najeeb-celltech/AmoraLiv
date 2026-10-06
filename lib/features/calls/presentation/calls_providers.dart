import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/injector.dart';
import '../data/calls_repository.dart';

final callsRepositoryProvider = Provider<CallsRepository>((_) => sl<CallsRepository>());
