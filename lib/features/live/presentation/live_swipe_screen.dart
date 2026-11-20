import 'package:flutter/material.dart';
import '../data/live_repository.dart';
import 'live_mini_player_service.dart';
import 'live_room_screen.dart';
import 'pip_permission_service.dart';

class LiveSwipeScreen extends StatefulWidget {
  final List<LiveRoom> rooms;
  final int initialIndex;

  const LiveSwipeScreen({
    super.key,
    required this.rooms,
    this.initialIndex = 0,
  });

  @override
  State<LiveSwipeScreen> createState() => _LiveSwipeScreenState();
}

class _LiveSwipeScreenState extends State<LiveSwipeScreen> with RouteAware {
  PageRoute<dynamic>? _pipSubscribedRoute;
  late PageController _pageController;
  late int _currentIndex;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute && route != _pipSubscribedRoute) {
      if (_pipSubscribedRoute != null) {
        livePipRouteObserver.unsubscribe(this);
      }
      _pipSubscribedRoute = route;
      livePipRouteObserver.subscribe(this, route);
      LiveMiniPlayerService.instance.setLiveRouteState(
        this,
        mounted: true,
        isForeground: route.isCurrent,
      );
    }
  }

  @override
  void didPush() => LiveMiniPlayerService.instance
      .setLiveRouteState(this, mounted: true, isForeground: true);

  @override
  void didPopNext() => LiveMiniPlayerService.instance
      .setLiveRouteState(this, mounted: true, isForeground: true);

  @override
  void didPushNext() => LiveMiniPlayerService.instance
      .setLiveRouteState(this, mounted: true, isForeground: false);

  @override
  void initState() {
    super.initState();
    LiveMiniPlayerService.instance.close();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    if (widget.rooms.isNotEmpty) {
      final room = widget.rooms[_currentIndex.clamp(0, widget.rooms.length - 1)];
      LiveMiniPlayerService.instance.registerActiveLiveStream(
        room: room,
        rooms: widget.rooms,
        currentIndex: _currentIndex,
      );
    }
  }

  @override
  void dispose() {
    livePipRouteObserver.unsubscribe(this);
    LiveMiniPlayerService.instance
        .setLiveRouteState(this, mounted: false, isForeground: false);
    LiveMiniPlayerService.instance.unregisterActiveLiveStream();
    _pageController.dispose();
    super.dispose();
  }

  bool _isMinimizing = false;

  Future<void> _minimize() async {
    if (_isMinimizing) return;
    _isMinimizing = true;
    if (widget.rooms.isEmpty) {
      LiveMiniPlayerService.instance.close();
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final isPipOn = await PipPermissionService.isPipModeEnabled();
    if (isPipOn && mounted) {
      final room = widget.rooms[_currentIndex.clamp(0, widget.rooms.length - 1)];
      await LiveMiniPlayerService.instance.showMiniPlayer(
        context: context,
        room: room,
        rooms: widget.rooms,
        currentIndex: _currentIndex,
      );
    } else if (mounted) {
      LiveMiniPlayerService.instance.close();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _minimize();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: PageView.builder(
          controller: _pageController,
          scrollDirection: Axis.vertical,
          onPageChanged: (idx) {
            _currentIndex = idx;
            if (widget.rooms.isNotEmpty) {
              final room = widget.rooms[idx.clamp(0, widget.rooms.length - 1)];
              LiveMiniPlayerService.instance.registerActiveLiveStream(
                room: room,
                rooms: widget.rooms,
                currentIndex: idx,
              );
            }
          },
          itemCount: widget.rooms.length,
          itemBuilder: (context, index) {
            return LiveRoomScreen(
              key: ValueKey(widget.rooms[index].id),
              room: widget.rooms[index],
              isHost: false,
              onBack: _minimize,
            );
          },
        ),
      ),
    );
  }
}

