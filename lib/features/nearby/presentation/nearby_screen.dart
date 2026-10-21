import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../../commerce/presentation/reseller_chip.dart';
import '../../profile/data/profile_repository.dart';
import '../data/nearby_repository.dart';
import '../../social/presentation/profile_view_screen.dart';
import 'nearby_providers.dart';

class NearbyScreen extends ConsumerStatefulWidget {
  const NearbyScreen({super.key});
  @override
  ConsumerState<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends ConsumerState<NearbyScreen> {
  List<NearbyUser> _users = [];
  bool _loading = false;
  String? _error;
  bool _needsPermission = false;
  bool _servicesDisabled = false;
  Position? _pos;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<Position?> _getLocation() async {
    final servicesEnabled = await Geolocator.isLocationServiceEnabled();
    if (!servicesEnabled) {
      setState(() => _servicesDisabled = true);
      return null;
    }
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      setState(() => _needsPermission = true);
      return null;
    }
    return Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(accuracy: LocationAccuracy.medium),
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
      _needsPermission = false;
      _servicesDisabled = false;
    });
    try {
      final pos = _pos ?? await _getLocation();
      if (pos == null) {
        setState(() => _loading = false);
        return;
      }
      _pos = pos;
      // Persist coords before querying so this device is discoverable too.
      try {
        await sl<ProfileRepository>().updateLocation(pos.latitude, pos.longitude);
      } catch (_) {}
      final list = await ref.read(nearbyRepositoryProvider).fetchNearby(
            lat: pos.latitude,
            lng: pos.longitude,
            maxKm: 50,
          );
      if (!mounted) return;
      setState(() => _users = list);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(nearbyRepositoryProvider);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            AmoraLivHeader(
              title: 'People',
              accentWord: 'Nearby',
              accentColor: AppColors.brandCyan,
              subtitle: 'Discover interesting people around you.',
              actions: [
                AmoraLivIconButton(
                  icon: LucideIcons.refreshCcw,
                  tooltip: 'Refresh',
                  tint: AppColors.brandCyan,
                  onPressed: _refresh,
                ),
              ],
            ),
            Expanded(child: RefreshIndicator(onRefresh: _refresh, child: _body(repo))),
          ],
        ),
      ),
    );
  }

  Widget _body(NearbyRepository repo) {
    if (_loading && _users.isEmpty) return AmoraLivPeopleShimmer();
    if (_servicesDisabled) {
      return ListView(children: [
        AmoraLivEmptyState(
          icon: LucideIcons.mapPinOff,
          color: AppColors.brandPrimary,
          title: 'Location services are off',
          subtitle: 'Enable location on your device to see people around you.',
          actionLabel: 'Open location settings',
          onAction: () async {
            await Geolocator.openLocationSettings();
            _refresh();
          },
        ),
      ]);
    }
    if (_needsPermission) {
      return ListView(children: [
        AmoraLivEmptyState(
          icon: LucideIcons.mapPin,
          color: AppColors.brandPrimary,
          title: 'Location access needed',
          subtitle: 'AmoraLiv uses your location to find people near you. This never leaves your device except to show you matches.',
          actionLabel: 'Grant access',
          onAction: () async {
            final perm = await Geolocator.requestPermission();
            if (perm == LocationPermission.deniedForever) {
              await Geolocator.openAppSettings();
            }
            _refresh();
          },
        ),
      ]);
    }
    if (_error != null) {
      return ListView(children: [
        AmoraLivEmptyState(
          icon: LucideIcons.circleAlert,
          color: AppColors.brandPrimary,
          title: 'Something went wrong',
          subtitle: _error,
          actionLabel: 'Try again',
          onAction: _refresh,
        ),
      ]);
    }
    if (_users.isEmpty) {
      return ListView(children: [
        AmoraLivEmptyState(
          icon: LucideIcons.sparkles,
          color: AppColors.brandPrimary,
          title: 'No one nearby yet',
          subtitle: 'Check back in a moment — new people join AmoraLiv every day.',
        ),
      ]);
    }
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.72,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
      ),
      itemCount: _users.length,
      itemBuilder: (context, i) => _card(_users[i], repo),
    );
  }

  Widget _card(NearbyUser u, NearbyRepository repo) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ProfileViewScreen(authId: u.userId, displayName: u.displayName),
      )),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [AppStyles.softShadow(blur: 14, alpha: 0.06)],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (u.avatarFileId != null)
                CachedNetworkImage(
                  imageUrl: repo.avatarUrl(u.avatarFileId),
                  fit: BoxFit.cover,
                  errorWidget: (_, _, _) => _placeholderAvatar(),
                )
              else
                _placeholderAvatar(),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black.withValues(alpha: 0.72)],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 12, right: 12, bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${u.displayName}${u.age != null ? ", ${u.age}" : ""}',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: -0.2),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                    if (u.isReseller) ...[
                      SizedBox(height: 4),
                      ResellerChip(compact: true),
                    ],
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(LucideIcons.mapPin, size: 12, color: Colors.white.withValues(alpha: 0.85)),
                        SizedBox(width: 4),
                        Text('${u.distanceKm} km away',
                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholderAvatar() => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.brandIndigo, AppColors.brandPink],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
        ),
        child: Center(child: Icon(LucideIcons.userRound, size: 48, color: Colors.white)),
      );
}
