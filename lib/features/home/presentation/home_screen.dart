import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/di/injector.dart';
import '../../../core/env/app_env.dart';
import '../../../core/location/device_location.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/presence_avatar.dart';
import '../../../core/widgets/amoraliv_brand.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../../calls/presentation/outgoing_call_screen.dart';
import '../../chat/presentation/chat_thread_screen.dart';
import '../../commerce/presentation/reseller_chip.dart';
import '../../nearby/data/nearby_repository.dart';
import '../../nearby/presentation/nearby_providers.dart';
import '../../notifications/presentation/notification_bell_button.dart';
import '../../profile/data/profile_repository.dart';
import '../../social/presentation/profile_view_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _loading = true;
  List<NearbyUser> _nearby = [];
  List<NearbyUser> _suggested = [];
  List<NearbyUser> _browse = [];
  Position? _pos;
  bool _needsPermission = false;
  bool _servicesDisabled = false;
  String? _error;
  String _myRole = '';
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _needsPermission = false;
      _servicesDisabled = false;
      _error = null;
    });
    try {
      try {
        final me = await sl<ProfileRepository>().loadMyProfile();
        _myRole = (me?.data['role'] as String?) ?? '';
      } catch (_) {}
      final pos = _pos ?? await _getLocation();
      _pos = pos;
      final repo = ref.read(nearbyRepositoryProvider);

      List<NearbyUser> nearby = [];
      if (pos != null) {
        try {
          await sl<ProfileRepository>()
              .updateLocation(pos.latitude, pos.longitude);
        } catch (_) {}
        nearby = await repo.fetchNearby(
          lat: pos.latitude,
          lng: pos.longitude,
          maxKm: 10,
          limit: 20,
        );
      }

      final suggested = await repo.fetchSuggested(
        lat: pos?.latitude,
        lng: pos?.longitude,
        limit: 5,
      );

      final browse = await repo.fetchBrowse(
        search: _searchCtrl.text.trim(),
        lat: pos?.latitude,
        lng: pos?.longitude,
        limit: 40,
      );

      if (!mounted) return;
      setState(() {
        _nearby = nearby;
        _suggested = suggested;
        _browse = browse;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _runBrowseSearch(String query) async {
    setState(() => _searching = true);
    try {
      final list = await ref.read(nearbyRepositoryProvider).fetchBrowse(
            search: query.trim(),
            lat: _pos?.latitude,
            lng: _pos?.longitude,
            limit: 40,
          );
      if (!mounted) return;
      setState(() => _browse = list);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(Duration(milliseconds: 350), () {
      _runBrowseSearch(value);
    });
  }

  Future<Position?> _getLocation() async {
    final probe = await DeviceLocation.probeForeground();
    if (probe.servicesDisabled) {
      setState(() => _servicesDisabled = true);
      return null;
    }
    if (probe.permissionDenied) {
      setState(() => _needsPermission = true);
      return null;
    }
    return probe.position;
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final emptyAll = _nearby.isEmpty && _suggested.isEmpty && _browse.isEmpty;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _bootstrap,
          child: _loading && emptyAll
              ? AmoraLivPeopleShimmer()
              : ListView(
                  padding: EdgeInsets.only(bottom: 28),
                  children: [
                    IgAppBar(
                      title: 'Live',
                      titleWidget: Align(
                        alignment: Alignment.centerLeft,
                        child: AmoraLivWordmark(height: 30),
                      ),
                      actions: [
                        NotificationBellButton(),
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Text(
                        'Nearby uses location. Suggested and Browse show members on AmoraLiv — online or offline (status on the avatar).',
                        style: TextStyle(
                          color: vox.muted,
                          fontSize: 13.5,
                          height: 1.35,
                        ),
                      ),
                    ),
                    _nearbyStrip(),
                    _sectionHeader(
                      'Suggested for you',
                      subtitle: 'Picks from everyone on AmoraLiv',
                      count: _suggested.length,
                    ),
                    _suggestedList(),
                    _sectionHeader(
                      'Browse all',
                      subtitle: 'All members — search by name',
                      count: _browse.length,
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: _onSearchChanged,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Search by name…',
                          prefixIcon: Icon(LucideIcons.search,
                              size: 18, color: vox.muted),
                          suffixIcon: _searching
                              ? Padding(
                                  padding: EdgeInsets.all(14),
                                  child: AmoraLivShimmer(
                                    child: AmoraLivShimmerBox(
                                      width: 16,
                                      height: 16,
                                      radius: 8,
                                    ),
                                  ),
                                )
                              : (_searchCtrl.text.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: Icon(LucideIcons.x,
                                          size: 16, color: vox.muted),
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        _runBrowseSearch('');
                                      },
                                    )),
                          filled: true,
                          fillColor: vox.card,
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: vox.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: vox.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                                color: AppColors.brandCyan, width: 1.4),
                          ),
                        ),
                      ),
                    ),
                    _browseList(),
                    if (_error != null) ...[
                      SizedBox(height: 12),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          _error!,
                          style: TextStyle(
                              color: AppColors.brandPink, fontSize: 12),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, {String? subtitle, int? count}) {
    final vox = context.amoraliv;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 18, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: vox.ink,
                  ),
                ),
                if (subtitle != null) ...[
                  SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: vox.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (count != null)
            Text(
              '$count',
              style: TextStyle(
                color: vox.muted,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
        ],
      ),
    );
  }

  Widget _nearbyStrip() {
    if (_servicesDisabled) {
      return _inlineNotice(
        icon: LucideIcons.mapPinOff,
        color: AppColors.brandPink,
        title: 'Turn on location',
        subtitle: 'Enable device location to see people close to you.',
        actionLabel: 'Open settings',
        onAction: () async {
          await Geolocator.openLocationSettings();
          _bootstrap();
        },
      );
    }
    if (_needsPermission) {
      return _inlineNotice(
        icon: LucideIcons.mapPin,
        color: AppColors.brandIndigo,
        title: 'Grant location',
        subtitle: 'AmoraLiv uses your location to find people near you.',
        actionLabel: 'Allow',
        onAction: () async {
          final perm = await Geolocator.requestPermission();
          if (perm == LocationPermission.deniedForever) {
            await Geolocator.openAppSettings();
          }
          _bootstrap();
        },
      );
    }
    if (_nearby.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Text(
              'Nearby',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: context.amoraliv.ink,
              ),
            ),
          ),
          _inlineNotice(
            icon: LucideIcons.sparkles,
            color: AppColors.brandCyan,
            title: 'No one nearby yet',
            subtitle: 'Within ~10 km of you. Check Browse all below.',
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Row(
            children: [
              Text(
                'Nearby',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: context.amoraliv.ink,
                ),
              ),
              Spacer(),
              Text(
                'Within 10 km',
                style: TextStyle(
                  color: context.amoraliv.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 14),
            itemCount: _nearby.length,
            separatorBuilder: (_, _) => SizedBox(width: 12),
            itemBuilder: (_, i) => _nearbyStoryTile(_nearby[i]),
          ),
        ),
      ],
    );
  }

  Widget _nearbyStoryTile(NearbyUser u) {
    final repo = ref.read(nearbyRepositoryProvider);
    return GestureDetector(
      onTap: () => _openProfile(u),
      child: SizedBox(
        width: 72,
        child: Column(
          children: [
            PresenceAvatar(
              size: 66,
              displayName: u.displayName,
              imageUrl: u.avatarFileId != null
                  ? repo.avatarUrl(u.avatarFileId)
                  : null,
              presence: u.presence,
            ),
            SizedBox(height: 4),
            Text(
              u.displayName.split(' ').first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'DM Sans',
                color: context.amoraliv.ink,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _suggestedList() {
    if (_suggested.isEmpty) {
      return _inlineNotice(
        icon: LucideIcons.sparkles,
        color: AppColors.brandIndigo,
        title: 'No suggestions yet',
        subtitle: 'Pull to refresh for a new random mix.',
      );
    }
    return Column(
      children: [
        for (final u in _suggested) _personRow(u, showDistance: u.distanceKm > 0),
      ],
    );
  }

  Widget _browseList() {
    if (_browse.isEmpty) {
      return _inlineNotice(
        icon: LucideIcons.users,
        color: AppColors.brandIndigo,
        title: _searchCtrl.text.trim().isEmpty
            ? 'No profiles yet'
            : 'No matches',
        subtitle: _searchCtrl.text.trim().isEmpty
            ? 'Come back soon — the community is growing.'
            : 'Try a different name spelling.',
      );
    }
    return Column(
      children: [
        for (final u in _browse) _personRow(u, showDistance: u.distanceKm > 0),
      ],
    );
  }

  Widget _personRow(NearbyUser u, {bool showDistance = false}) {
    final repo = ref.read(nearbyRepositoryProvider);
    final vox = context.amoraliv;
    final subtitle = u.occupation?.isNotEmpty == true
        ? u.occupation!
        : (showDistance ? '${u.distanceKm} km away' : (u.bio?.isNotEmpty == true ? u.bio! : 'AmoraLiv member'));
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: AmoraLivCard(
        padding: EdgeInsets.fromLTRB(12, 12, 10, 12),
        onTap: () => _openProfile(u),
        child: Row(
          children: [
            PresenceAvatar(
              size: 52,
              displayName: u.displayName,
              imageUrl: u.avatarFileId != null
                  ? repo.avatarUrl(u.avatarFileId)
                  : null,
              presence: u.presence,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    u.displayName + (u.age != null ? ', ${u.age}' : ''),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      color: vox.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (u.isReseller) ...[
                    SizedBox(height: 4),
                    ResellerChip(compact: true),
                  ],
                  SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'DM Sans',
                      color: vox.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 6),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                gradient: const LinearGradient(
                  colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ChatThreadScreen(
                      otherAuthId: u.userId, otherDisplayName: u.displayName),
                )),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(64, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                child: const Text('Chat'),
              ),
            ),
            if (AppEnv.enablePrivateCalls && _myRole == 'boy')
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => OutgoingCallScreen(
                    calleeAuthId: u.userId,
                    calleeName: u.displayName,
                    kind: 'audio',
                  ),
                )),
                icon: Icon(LucideIcons.phone, size: 18, color: vox.ink),
              ),
          ],
        ),
      ),
    );
  }

  void _openProfile(NearbyUser u) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) =>
          ProfileViewScreen(authId: u.userId, displayName: u.displayName),
    ));
  }

  Widget _inlineNotice({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: AmoraLivCard(
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: color, size: 22),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: context.amoraliv.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 15)),
                  SizedBox(height: 2),
                  Text(subtitle,
                      style: TextStyle(
                          color: context.amoraliv.subtle,
                          fontSize: 13,
                          height: 1.3)),
                ],
              ),
            ),
            if (actionLabel != null) ...[
              SizedBox(width: 8),
              TextButton(
                onPressed: onAction,
                child: Text(actionLabel,
                    style:
                        TextStyle(color: color, fontWeight: FontWeight.w800)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
