import 'package:flutter/material.dart';
import '../data/live_repository.dart';
import 'live_mini_player_service.dart';
import 'live_room_screen.dart';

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

class _LiveSwipeScreenState extends State<LiveSwipeScreen> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    LiveMiniPlayerService.instance.close();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _minimize() {
    if (widget.rooms.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    final room = widget.rooms[_currentIndex.clamp(0, widget.rooms.length - 1)];
    LiveMiniPlayerService.instance.showMiniPlayer(
      context: context,
      room: room,
      rooms: widget.rooms,
      currentIndex: _currentIndex,
    );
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
          onPageChanged: (idx) => _currentIndex = idx,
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

