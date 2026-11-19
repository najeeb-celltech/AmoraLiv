import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../core/env/app_env.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../../../core/widgets/current_user_avatar.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../calls/data/calls_repository.dart';
import '../../calls/presentation/calls_providers.dart';
import '../../chat/data/chat_repository.dart';
import '../../chat/presentation/chat_folder_detail_screen.dart';
import '../../chat/presentation/chat_providers.dart';
import '../../chat/presentation/chat_requests_screen.dart';
import '../../chat/presentation/chat_thread_screen.dart';
import '../../chat/presentation/create_new_list_screen.dart';
import '../../chat/presentation/new_message_screen.dart';
import '../../social/data/social_repository.dart';
import '../../social/presentation/social_providers.dart';
import '../../wallet/presentation/wallet_providers.dart';
import '../../wallet/presentation/wallet_screen.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});
  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen>
    with SingleTickerProviderStateMixin {
  TabController? _controller;

  List<CallHistoryItem> _calls = [];
  List<ChatThread> _threads = [];
  final Map<String, String> _chatNames = {};
  final Map<String, String> _callNames = {};
  bool _loadingCalls = false;
  bool _loadingChats = false;
  bool _loadingMoreChats = false;
  bool _hasMoreChats = true;
  final _chatScroll = ScrollController();

  // Search & Folders state
  bool _searchOpen = false;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String? _selectedFolderId;

  // Profile & wallet state for the header
  int _coinBalance = 0;

  bool get _showCalls => AppEnv.enablePrivateCalls;

  @override
  void initState() {
    super.initState();
    if (_showCalls) {
      _controller = TabController(length: 2, vsync: this);
      _loadCalls();
    }
    _loadChats();
    _chatScroll.addListener(_onChatScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadMe();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _chatScroll.removeListener(_onChatScroll);
    _chatScroll.dispose();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _loadMe() async {
    try {
      final wallet = await ref.read(walletRepositoryProvider).loadWallet();
      if (mounted) {
        setState(() {
          _coinBalance = wallet.coinBalance;
        });
      }
    } catch (_) {}
  }

  void _onChatScroll() {
    if (!_hasMoreChats || _loadingMoreChats || _loadingChats) return;
    if (!_chatScroll.hasClients) return;
    if (_chatScroll.position.pixels >=
        _chatScroll.position.maxScrollExtent - 400) {
      _loadMoreChats();
    }
  }

  Future<void> _loadCalls() async {
    setState(() => _loadingCalls = true);
    try {
      final list =
          await ref.read(callsRepositoryProvider).loadHistory(limit: 12);
      if (!mounted) return;
      setState(() => _calls = list);

      final repo = ref.read(chatRepositoryProvider);
      for (final c in list) {
        if (_callNames.containsKey(c.otherAuthId)) continue;
        repo.displayNameFor(c.otherAuthId).then((n) {
          if (!mounted) return;
          setState(() => _callNames[c.otherAuthId] = n);
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingCalls = false);
    }
  }

  Future<void> _loadChats() async {
    setState(() => _loadingChats = true);
    try {
      final repo = ref.read(chatRepositoryProvider);
      final list = await repo.listMyThreads(limit: 12);
      if (!mounted) return;
      setState(() {
        _threads = list;
        _hasMoreChats = list.length >= 12;
      });

      for (final t in list) {
        if (_chatNames.containsKey(t.otherAuthId)) continue;
        repo.displayNameFor(t.otherAuthId).then((n) {
          if (!mounted) return;
          setState(() => _chatNames[t.otherAuthId] = n);
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingChats = false);
    }
  }

  Future<void> _loadMoreChats() async {
    if (_loadingMoreChats || !_hasMoreChats) return;
    setState(() => _loadingMoreChats = true);
    try {
      final repo = ref.read(chatRepositoryProvider);
      final list = await repo.listMyThreads(limit: 40);
      if (!mounted) return;
      final seen = _threads.map((t) => t.id).toSet();
      final extra = list.where((t) => seen.add(t.id)).toList();
      setState(() {
        _threads = [..._threads, ...extra];
        _hasMoreChats = false;
      });
      for (final t in extra) {
        if (_chatNames.containsKey(t.otherAuthId)) continue;
        repo.displayNameFor(t.otherAuthId).then((n) {
          if (!mounted) return;
          setState(() => _chatNames[t.otherAuthId] = n);
        });
      }
    } catch (_) {
      if (mounted) setState(() => _hasMoreChats = false);
    } finally {
      if (mounted) setState(() => _loadingMoreChats = false);
    }
  }

  Future<void> _refreshAll() async {
    await _loadMe();
    if (_showCalls) {
      await Future.wait([_loadCalls(), _loadChats()]);
    } else {
      await _loadChats();
    }
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final socialRepo = ref.read(socialRepositoryProvider);
    final activeTab = ref.watch(homeTabIndexProvider);
    final isChatTab = activeTab == 4 || (ModalRoute.of(context)?.canPop ?? false);

    return PopScope(
      canPop: !(_searchOpen && isChatTab),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _searchOpen && isChatTab) {
          FocusScope.of(context).unfocus();
          setState(() {
            _searchOpen = false;
            _searchCtrl.clear();
            _searchQuery = '';
          });
        }
      },
      child: Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        top: true,
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top header bar ──────────────────────────────────────────
            _buildHeader(vox, socialRepo),

            // ── Inline Search Bar when search icon is clicked ───────────
            if (_searchOpen)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: context.isDark ? const Color(0xFF2C2C2E) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: context.isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E7EB),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const Icon(Icons.search, color: Color(0xFF9CA3AF), size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          autofocus: true,
                          textAlignVertical: TextAlignVertical.center,
                          onChanged: (val) {
                            setState(() {
                              _searchQuery = val.trim();
                            });
                          },
                          style: TextStyle(
                            fontSize: 16,
                            fontFamily: 'Roboto',
                            color: context.isDark ? Colors.white : const Color(0xFF1E1E1E),
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Search creators or conversations...',
                            hintStyle: TextStyle(
                              color: Color(0xFF9CA3AF),
                              fontFamily: 'Roboto',
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            filled: false,
                            contentPadding: EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                      if (_searchQuery.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchCtrl.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                          child: const Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: Color(0xFF9E9E9E),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            // ── Optional Calls / Chats tab bar ─────────────────────────
            if (!_searchOpen && _showCalls && _controller != null) ...[
              const SizedBox(height: 12),
              _tabs(),
            ],

            // ── Main content ─────────────────────────────────────────────
            Expanded(
              child: _searchOpen
                  ? _buildSearchResults(vox)
                  : (_showCalls && _controller != null
                      ? TabBarView(
                          controller: _controller,
                          children: [
                            _callsTab(),
                            _chatsTab(vox),
                          ],
                        )
                      : _chatsTab(vox)),
            ),
          ],
        ),
      ),
    ),
    );
  }

  void _openChatWithCreator(ChatCreatorItem creator) {
    ChatRepository.registerChatPeer(
      authId: creator.id,
      displayName: creator.name,
      avatarUrl: creator.avatarUrl,
      assetAvatar: creator.assetAvatar,
      isOnline: creator.isOnline,
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatThreadScreen(
          otherAuthId: creator.id,
          otherDisplayName: creator.name,
        ),
      ),
    ).then((_) => _refreshAll());
  }

  ChatFolder? _selectedFolder(List<ChatFolder> folders) {
    if (_selectedFolderId == null) return null;
    for (final f in folders) {
      if (f.id == _selectedFolderId) return f;
    }
    return null;
  }

  List<ChatThread> _getDisplayThreads(List<ChatFolder> folders) {
    final folder = _selectedFolder(folders);
    if (folder == null) return _threads;

    final byOtherId = {for (final t in _threads) t.otherAuthId: t};
    final result = <ChatThread>[];
    for (final userId in folder.chatUserIds) {
      final existing = byOtherId[userId];
      if (existing != null) {
        result.add(existing);
      } else {
        final item = resolveChatUserItem(userId);
        result.add(
          ChatThread(
            id: 'folder_member_$userId',
            boyId: 'my_auth_id',
            girlId: userId,
            otherAuthId: userId,
            lastMessagePreview: item.bio.isNotEmpty
                ? item.bio
                : 'Tap to start a conversation',
            lastMessageAt: null,
            unread: 0,
          ),
        );
      }
    }
    return result;
  }

  void _openFolderPicker(ChatFolder folder) {
    showAddFolderMembersSheet(
      context,
      title: 'Add to "${folder.name}"',
      confirmLabel: 'Save',
      initialSelectedIds: folder.chatUserIds.toSet(),
      onSelected: (picked) {
        ref
            .read(chatFoldersProvider.notifier)
            .updateFolderMembers(folder.id, picked.map((c) => c.id).toList());
      },
    );
  }

  Future<void> _showFolderActionsMenu(ChatFolder folder) async {
    final vox = context.amoraliv;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: vox.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(LucideIcons.userPlus, color: AppColors.brandPink),
                title: Text('Add others to folder', style: TextStyle(color: vox.ink)),
                onTap: () => Navigator.pop(ctx, 'add'),
              ),
              ListTile(
                leading: Icon(LucideIcons.folderOpen, color: vox.ink),
                title: Text('Manage members', style: TextStyle(color: vox.ink)),
                onTap: () => Navigator.pop(ctx, 'manage'),
              ),
              ListTile(
                leading: Icon(LucideIcons.pencil, color: vox.ink),
                title: Text('Rename list', style: TextStyle(color: vox.ink)),
                onTap: () => Navigator.pop(ctx, 'rename'),
              ),
              ListTile(
                leading: const Icon(LucideIcons.trash2, color: Color(0xFFEF4444)),
                title: const Text(
                  'Delete folder',
                  style: TextStyle(color: Color(0xFFEF4444)),
                ),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'add':
        _openFolderPicker(folder);
      case 'manage':
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatFolderDetailScreen(folderId: folder.id),
          ),
        );
      case 'rename':
        await showRenameFolderDialog(context, ref, folder);
      case 'delete':
        final deleted = await confirmDeleteFolderDialog(context, ref, folder);
        if (deleted && mounted && _selectedFolderId == folder.id) {
          setState(() => _selectedFolderId = null);
        }
    }
  }

  Widget _folderChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
    required AmoraLivColors vox,
  }) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : null,
          color: isSelected ? null : vox.inputFill,
          borderRadius: BorderRadius.circular(17),
          border: isSelected
              ? null
              : Border.all(
                  color: vox.border,
                  width: 1.0,
                ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? Colors.white : vox.ink,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults(AmoraLivColors vox) {
    final allCreators = defaultChatCreators;
    final matchingCreators = _searchQuery.isEmpty
        ? allCreators
        : allCreators.where((c) =>
            c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            c.bio.toLowerCase().contains(_searchQuery.toLowerCase())).toList();

    final matchingThreads = _searchQuery.isEmpty
        ? _threads
        : _threads.where((t) {
            final name = _chatNames[t.otherAuthId]?.toLowerCase() ?? '';
            final prev = t.lastMessagePreview?.toLowerCase() ?? '';
            final q = _searchQuery.toLowerCase();
            return name.contains(q) || prev.contains(q);
          }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        // Creators Section Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Creators',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: vox.ink,
              ),
            ),
            Text(
              '${matchingCreators.length} found',
              style: TextStyle(fontSize: 12, color: vox.muted, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (matchingCreators.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'No creators matching "$_searchQuery"',
              style: TextStyle(color: vox.muted, fontSize: 13),
            ),
          )
        else
          for (final creator in matchingCreators.take(8))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AmoraLivCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onTap: () => _openChatWithCreator(creator),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundImage: creator.assetAvatar != null
                              ? AssetImage(creator.assetAvatar!) as ImageProvider
                              : null,
                          child: creator.assetAvatar == null
                              ? Text(
                                  creator.name.isNotEmpty ? creator.name[0].toUpperCase() : '?',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                )
                              : null,
                        ),
                        if (creator.isOnline)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: const Color(0xFF00E676),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            creator.name,
                            style: TextStyle(
                              color: vox.ink,
                              fontWeight: FontWeight.w500,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            creator.bio,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: vox.muted, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.brandPink.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(LucideIcons.messageCircle, size: 14, color: AppColors.brandPink),
                          SizedBox(width: 4),
                          Text(
                            'Chat',
                            style: TextStyle(
                              color: AppColors.brandPink,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

        if (matchingThreads.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Conversations',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: vox.ink,
            ),
          ),
          const SizedBox(height: 10),
          for (final t in matchingThreads)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _threadRow(vox, t),
            ),
        ],
      ],
    );
  }

  // ─── Header: avatar + coin pill + refresh + bell ─────────────────────────

  Widget _buildHeader(AmoraLivColors vox, SocialRepository socialRepo) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            if (ModalRoute.of(context)?.canPop ?? false) ...[
              TapBounce(
                onTap: () => Navigator.of(context).pop(),
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: vox.ink,
                    size: 20,
                  ),
                ),
              ),
            ],
            // Profile avatar
            const CurrentUserAvatar(showBadge: true),
            const SizedBox(width: 8),

            // Coin balance pill [🟡 balance +]
            TapBounce(
              onTap: () => openWalletScreen(context, ref),
              child: Container(
                height: 28,
                padding: const EdgeInsets.fromLTRB(4, 2, 3, 2),
                decoration: BoxDecoration(
                  color: context.isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF1F2F6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Gold coin circle
                    Container(
                      width: 15,
                      height: 15,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFFFC700),
                      ),
                      child: Center(
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFE6A800),
                              width: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Balance text
                    Text(
                      '$_coinBalance',
                      style: TextStyle(
                        color: context.isDark ? Colors.white : const Color(0xFF1E1E1E),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Pink plus button (navigates to Coins page)
                    TapBounce(
                      key: const Key('chat_coin_plus_button'),
                      onTap: () => openWalletScreen(context, ref),
                      child: Container(
                        width: 19,
                        height: 19,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Spacer(),

            // Search icon (consistent search icon)
            TapBounce(
              onTap: () {
                setState(() {
                  _searchOpen = !_searchOpen;
                  if (!_searchOpen) {
                    _searchCtrl.clear();
                    _searchQuery = '';
                  }
                });
              },
              child: SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  LucideIcons.search,
                  color: _searchOpen ? const Color(0xFFFA22CC) : vox.ink,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 2),

            // Chat request icon
            TapBounce(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ChatRequestsScreen(),
                  ),
                ).then((_) => _refreshAll());
              },
              child: SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  Icons.person_add_alt_1_rounded,
                  color: vox.ink,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 2),

            // New message icon
            TapBounce(
              onTap: () async {
                final createdFolderId =
                    await Navigator.of(context).push<String>(
                  MaterialPageRoute(
                    builder: (_) => const NewMessageScreen(),
                  ),
                );
                if (!mounted) return;
                await _refreshAll();
                if (!mounted) return;
                if (createdFolderId != null && createdFolderId.isNotEmpty) {
                  if (_showCalls &&
                      _controller != null &&
                      _controller!.index != 1) {
                    _controller!.animateTo(1);
                  }
                  setState(() {
                    _searchOpen = false;
                    _selectedFolderId = createdFolderId;
                  });
                }
              },
              child: SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  LucideIcons.squarePen,
                  color: vox.ink,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Calls / Chats tab switcher ───────────────────────────────────────────

  Widget _tabs() {
    final vox = context.amoraliv;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 4),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: vox.inputFill,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: vox.border),
        ),
        child: TabBar(
          controller: _controller!,
          padding: EdgeInsets.all(4),
          labelPadding: EdgeInsets.zero,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          indicator: BoxDecoration(
            color: vox.card,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              AppStyles.softShadow(
                blur: 10,
                alpha: context.isDark ? 0.2 : 0.06,
              ),
            ],
          ),
          labelColor: vox.ink,
          unselectedLabelColor: vox.muted,
          labelStyle: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2),
          unselectedLabelStyle:
              TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
          tabs: [
            Tab(child: _TabLabel(icon: LucideIcons.phone, text: 'Calls')),
            Tab(
                child:
                    _TabLabel(icon: LucideIcons.messageCircle, text: 'Chats')),
          ],
        ),
      ),
    );
  }

  // ─── Calls tab ────────────────────────────────────────────────────────────

  Widget _callsTab() {
    if (_loadingCalls && _calls.isEmpty) return AmoraLivListShimmer();
    if (_calls.isEmpty) {
      return ListView(children: [
        AmoraLivEmptyState(
          icon: LucideIcons.phoneOff,
          color: AppColors.brandPrimary,
          title: 'No calls yet',
          subtitle: 'When you start or receive a call it will show up here.',
        ),
      ]);
    }
    return RefreshIndicator(
      onRefresh: _loadCalls,
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(16, 6, 16, 96),
        itemCount: _calls.length,
        separatorBuilder: (_, _) => SizedBox(height: 10),
        itemBuilder: (_, i) => _callRow(_calls[i]),
      ),
    );
  }

  Widget _callRow(CallHistoryItem c) {
    final missed = c.status == 'missed' || c.status == 'rejected';
    final outgoing = c.isOutgoing;
    final color = missed
        ? AppColors.brandPink
        : outgoing
            ? AppColors.brandIndigo
            : AppColors.brandTeal;
    final icon = missed
        ? LucideIcons.phoneMissed
        : outgoing
            ? LucideIcons.phoneOutgoing
            : LucideIcons.phoneIncoming;
    final displayName = _callNames[c.otherAuthId] ?? ChatRepository.nameFor(c.otherAuthId);
    return AmoraLivCard(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
            child: Icon(icon, color: color, size: 20),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: context.amoraliv.ink,
                      fontWeight: FontWeight.w500,
                      fontSize: 15),
                ),
                SizedBox(height: 3),
                Row(
                  children: [
                    Icon(
                      c.kind == 'video' ? LucideIcons.video : LucideIcons.phone,
                      size: 11,
                      color: context.amoraliv.muted,
                    ),
                    SizedBox(width: 4),
                    Text(
                      _statusLabel(c),
                      style: TextStyle(
                          color: context.amoraliv.subtle,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                timeago.format(c.createdAt),
                style: TextStyle(
                    color: context.amoraliv.muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600),
              ),
              if (c.coinsCharged > 0)
                Text(
                  '${c.coinsCharged} coins',
                  style: TextStyle(
                      color: AppColors.brandTeal,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _statusLabel(CallHistoryItem c) {
    if (c.status == 'missed') return 'Missed';
    if (c.status == 'rejected') {
      return c.isOutgoing ? 'Declined' : 'Rejected';
    }
    if (c.durationSec > 0) {
      final m = c.durationSec ~/ 60;
      final s = c.durationSec % 60;
      return '${c.isOutgoing ? "Outgoing" : "Incoming"} · ${m}m ${s}s';
    }
    return c.isOutgoing ? 'Outgoing' : 'Incoming';
  }

  Widget _buildChatTitleAndFolders(
    AmoraLivColors vox,
    List<ChatFolder> folders,
    ChatFolder? selectedFolder,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── "Chat" title ──────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Text(
            'Chat',
            style: TextStyle(
              color: vox.ink,
              fontSize: 20,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.2,
            ),
          ),
        ),

        // ── Folder Filter Pills (if custom lists exist) ─────────────
        if (folders.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
            child: SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _folderChip(
                    label: 'All Chats',
                    isSelected: selectedFolder == null,
                    onTap: () => setState(() => _selectedFolderId = null),
                    vox: vox,
                  ),
                  const SizedBox(width: 8),
                  for (final f in folders)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _folderChip(
                        label: f.name,
                        isSelected: selectedFolder?.id == f.id,
                        onTap: () => setState(() => _selectedFolderId = f.id),
                        onLongPress: () => _showFolderActionsMenu(f),
                        vox: vox,
                      ),
                    ),
                ],
              ),
            ),
          ),

        // ── Selected Folder Quick Controls (add others / manage) ──
        if (selectedFolder != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 16, 2),
            child: Row(
              children: [
                Icon(
                  LucideIcons.folder,
                  size: 15,
                  color: AppColors.brandPink,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${selectedFolder.name} · ${selectedFolder.chatUserIds.length} ${selectedFolder.chatUserIds.length == 1 ? 'person' : 'people'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: vox.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _openFolderPicker(selectedFolder),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                  icon: const Icon(
                    LucideIcons.userPlus,
                    size: 15,
                    color: AppColors.brandPink,
                  ),
                  label: const Text(
                    'Add',
                    style: TextStyle(
                      color: AppColors.brandPink,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Manage folder',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _showFolderActionsMenu(selectedFolder),
                  icon: Icon(Icons.more_horiz, size: 19, color: vox.muted),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ─── Chats tab ────────────────────────────────────────────────────────────

  Widget _chatsTab(AmoraLivColors vox) {
    final folders = ref.watch(chatFoldersProvider);
    final selectedFolder = _selectedFolder(folders);
    final displayThreads = _getDisplayThreads(folders);

    if (_loadingChats && displayThreads.isEmpty) return AmoraLivListShimmer();

    return RefreshIndicator(
      color: Color(0xFFFA22CC),
      onRefresh: _loadChats,
      child: CustomScrollView(
        controller: _chatScroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // "Chat" title & folders (scrolls with chat content)
          SliverToBoxAdapter(
            child: _buildChatTitleAndFolders(vox, folders, selectedFolder),
          ),

          if (displayThreads.isEmpty) ...[
            if (selectedFolder != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.viewPaddingOf(context).bottom + 64,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: AmoraLivEmptyState(
                        icon: LucideIcons.messageCircle,
                        color: AppColors.brandPink,
                        title: 'No one in "${selectedFolder.name}" yet',
                        subtitle:
                            'Add others to this folder to organize your conversations.',
                      ),
                    ),
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    AmoraLivEmptyState(
                      icon: LucideIcons.messageCircle,
                      color: AppColors.brandPink,
                      title: 'No conversations yet',
                      subtitle:
                          'When you start chatting with someone, threads will show up here.',
                    ),
                    _suggestedCreatorsSection(vox),
                    const SizedBox(height: 96),
                  ],
                ),
              ),
          ] else ...[
            // Active / online users horizontal story row (All Chats only)
            if (selectedFolder == null) ...[
              SliverToBoxAdapter(
                child: _activeUsersRow(vox),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 8)),
            ] else
              const SliverToBoxAdapter(child: SizedBox(height: 6)),

            // Conversation list
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) {
                  if (i >= displayThreads.length) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        ),
                      ),
                    );
                  }
                  return _threadRow(vox, displayThreads[i]);
                },
                childCount: displayThreads.length + (_loadingMoreChats ? 1 : 0),
              ),
            ),

            // Suggested Creators section directly below existing chats
            if (selectedFolder == null)
              SliverToBoxAdapter(
                child: _suggestedCreatorsSection(vox),
              ),

            // Bottom padding for nav bar
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ],
      ),
    );
  }

  // ─── Suggested Creators Section ───────────────────────────────────────────

  Widget _suggestedCreatorsSection(AmoraLivColors vox) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Suggested Creators',
            style: TextStyle(
              color: vox.ink,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 16),
          _suggestedCreatorRow(
            vox: vox,
            name: 'Alice',
            status: 'I am open to match',
            assetImage: 'assets/images/creator_alice.png',
            authId: 'creator_alice',
          ),
          SizedBox(height: 16),
          _suggestedCreatorRow(
            vox: vox,
            name: 'Bob',
            status: 'Open for chatting',
            assetImage: 'assets/images/creator_bob.png',
            authId: 'creator_bob',
          ),
        ],
      ),
    );
  }

  Widget _suggestedCreatorRow({
    required AmoraLivColors vox,
    required String name,
    required String status,
    required String assetImage,
    required String authId,
  }) {
    return InkWell(
      onTap: () => _openCreatorChat(authId: authId, name: name),
      borderRadius: BorderRadius.circular(12),
      child: Row(
        children: [
          // Circular avatar image
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
            ),
            child: ClipOval(
              child: Image.asset(
                assetImage,
                width: 52,
                height: 52,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _gradientAvatar(name, 52),
              ),
            ),
          ),
          SizedBox(width: 14),

          // Name and status subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: vox.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: vox.muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(width: 12),

          // Stadium outline button "👋 Say Hi"
          TapBounce(
            onTap: () => _openCreatorChat(authId: authId, name: name),
            child: Container(
              height: 38,
              padding: EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: context.isDark
                      ? Color(0xFF555555)
                      : Color(0xFF8E8E93),
                  width: 1.2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '👋',
                    style: TextStyle(fontSize: 15),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Say Hi',
                    style: TextStyle(
                      color: vox.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openCreatorChat({required String authId, required String name}) {
    ChatRepository.registerChatPeer(
      authId: authId,
      displayName: name,
      assetAvatar: authId == 'creator_alice'
          ? 'assets/images/creator_alice.png'
          : authId == 'creator_bob'
              ? 'assets/images/creator_bob.png'
              : null,
      isOnline: true,
    );
    Navigator.of(context)
        .push(MaterialPageRoute(
          builder: (_) => ChatThreadScreen(
            otherAuthId: authId,
            otherDisplayName: name,
          ),
        ))
        .then((_) => _loadChats());
  }

  // ─── Active / Online users horizontal carousel ────────────────────────────

  Widget _activeUsersRow(AmoraLivColors vox) {
    // Only show online contacts (non-Amora threads)
    final onlineThreads = _threads.where((t) {
      if (t.otherAuthId == 'mock_amora') return false;
      return ChatRepository.isUserOnline(t.otherAuthId);
    }).toList();
    if (onlineThreads.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 104,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        itemCount: onlineThreads.length,
        itemBuilder: (_, i) {
          final t = onlineThreads[i];
          final displayName = _chatNames[t.otherAuthId] ?? ChatRepository.nameFor(t.otherAuthId);
          final avatarUrl = ChatRepository.avatarForMock(t.otherAuthId);
          final assetAvatar = ChatRepository.assetAvatarFor(t.otherAuthId);
          final isOnline = ChatRepository.isUserOnline(t.otherAuthId);
          final isLive = ChatRepository.isUserLive(t.otherAuthId);

          Widget avatarImage;
          if (assetAvatar != null && assetAvatar.isNotEmpty) {
            avatarImage = Image.asset(
              assetAvatar,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _gradientAvatar(displayName, 60),
            );
          } else if (avatarUrl != null && avatarUrl.isNotEmpty) {
            avatarImage = CachedNetworkImage(
              imageUrl: avatarUrl,
              fit: BoxFit.cover,
              placeholder: (_, _) => _gradientAvatar(displayName, 60),
              errorWidget: (_, _, _) => _gradientAvatar(displayName, 60),
            );
          } else {
            avatarImage = _gradientAvatar(displayName, 60);
          }

          return GestureDetector(
            onTap: () => _openThread(t),
            child: Container(
              width: 72,
              margin: const EdgeInsets.only(right: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        padding: EdgeInsets.all(isLive ? 2.2 : 0),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: isLive
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFFFA22CC),
                                    Color(0xFF936CE0),
                                    Color(0xFF34ACEA),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : null,
                        ),
                        child: isLive
                            ? Container(
                                padding: const EdgeInsets.all(1.8),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).scaffoldBackgroundColor,
                                  shape: BoxShape.circle,
                                ),
                                child: ClipOval(child: avatarImage),
                              )
                            : ClipOval(child: avatarImage),
                      ),
                      // Green online indicator dot only if online
                      if (isOnline)
                        Positioned(
                          bottom: 0,
                          right: 1,
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: const Color(0xFF00E676),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Theme.of(context).scaffoldBackgroundColor,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    displayName.isEmpty ? '…' : displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: vox.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Single conversation row ──────────────────────────────────────────────

  Widget _threadRow(AmoraLivColors vox, ChatThread t) {
    final displayName = _chatNames[t.otherAuthId] ?? ChatRepository.nameFor(t.otherAuthId);
    final isAmora = t.otherAuthId == 'mock_amora';
    final avatarUrl = ChatRepository.avatarForMock(t.otherAuthId);
    final assetAvatar = ChatRepository.assetAvatarFor(t.otherAuthId);
    final isOnline = ChatRepository.isUserOnline(t.otherAuthId);
    final isLive = ChatRepository.isUserLive(t.otherAuthId);

    Widget avatarWidget;
    if (isAmora) {
      avatarWidget = _amoraSquircleAvatar();
    } else if (assetAvatar != null && assetAvatar.isNotEmpty) {
      avatarWidget = ClipOval(
        child: Image.asset(
          assetAvatar,
          width: 54,
          height: 54,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _gradientAvatar(displayName, 54),
        ),
      );
    } else if (avatarUrl != null && avatarUrl.isNotEmpty) {
      avatarWidget = ClipOval(
        child: CachedNetworkImage(
          imageUrl: avatarUrl,
          width: 54,
          height: 54,
          fit: BoxFit.cover,
          placeholder: (_, _) => _gradientAvatar(displayName, 54),
          errorWidget: (_, _, _) => _gradientAvatar(displayName, 54),
        ),
      );
    } else {
      avatarWidget = _gradientAvatar(displayName, 54);
    }

    return InkWell(
      onTap: () => _openThread(t),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            // ── Avatar with green dot only if online ───────────────────
            Stack(
              clipBehavior: Clip.none,
              children: [
                if (isLive && !isAmora)
                  Container(
                    width: 54,
                    height: 54,
                    padding: const EdgeInsets.all(2.2),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFFFA22CC),
                          Color(0xFF936CE0),
                          Color(0xFF34ACEA),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(1.8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        shape: BoxShape.circle,
                      ),
                      child: ClipOval(child: avatarWidget),
                    ),
                  )
                else
                  SizedBox(
                    width: 54,
                    height: 54,
                    child: avatarWidget,
                  ),
                if (isOnline && !isAmora)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E676),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          width: 2.2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(width: 14),

            // ── Name + preview ─────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: vox.ink,
                      fontWeight: FontWeight.w500,
                      fontSize: 16.5,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    t.lastMessagePreview ?? 'Say hi 👋',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF8E8E93),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),

            // ── Time badge ─────────────────────────────────────────────
            if (t.lastMessageAt != null) ...[
              const SizedBox(width: 8),
              Text(
                timeago.format(t.lastMessageAt!, locale: 'en_short'),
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
    );
  }

  // ─── Amora squircle avatar (lilac gradient + hearts icon) ─────────────────

  Widget _amoraSquircleAvatar() {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [Color(0xFFE9D7FE), Color(0xFFD6BBFB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const _AmoraHeartsIcon(),
    );
  }

  // ─── Gradient initial fallback avatar ─────────────────────────────────────

  Widget _gradientAvatar(String name, double size) {
    final initial =
        name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            AppColors.brandPink,
            AppColors.brandIndigo,
            AppColors.brandCyan,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: size * 0.37,
        ),
      ),
    );
  }

  // ─── Navigation helper ────────────────────────────────────────────────────

  void _openThread(ChatThread t) {
    final displayName = _chatNames[t.otherAuthId] ?? ChatRepository.nameFor(t.otherAuthId);
    Navigator.of(context)
        .push(MaterialPageRoute(
          builder: (_) => ChatThreadScreen(
            otherAuthId: t.otherAuthId,
            otherDisplayName: displayName,
          ),
        ))
        .then((_) => _loadChats());
  }
}

// ─── Amora 3D hearts icon widget ─────────────────────────────────────────────

class _AmoraHeartsIcon extends StatelessWidget {
  const _AmoraHeartsIcon();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 54,
      height: 54,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Back heart (dark purple / indigo)
          Positioned(
            left: 8,
            top: 12,
            child: Transform.rotate(
              angle: -0.25,
              child: Icon(
                Icons.favorite_rounded,
                color: Color(0xFF6B21A8),
                size: 28,
              ),
            ),
          ),
          // Front heart (vivid magenta/pink)
          Positioned(
            right: 8,
            bottom: 10,
            child: Transform.rotate(
              angle: 0.2,
              child: Icon(
                Icons.favorite_rounded,
                color: Color(0xFFFA22CC),
                size: 26,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Tab label helper ─────────────────────────────────────────────────────────

class _TabLabel extends StatelessWidget {
  final IconData icon;
  final String text;
  const _TabLabel({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 16),
        SizedBox(width: 6),
        Text(text),
      ],
    );
  }
}
