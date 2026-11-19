import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../core/di/injector.dart';
import '../../../core/presence/presence_status.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/presence_avatar.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../../profile/data/profile_repository.dart';
import '../data/chat_repository.dart';
import 'chat_folder_detail_screen.dart';
import 'chat_providers.dart';
import 'chat_requests_screen.dart';
import 'chat_thread_screen.dart';
import 'create_new_list_screen.dart';
import 'new_message_screen.dart';

class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key});
  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> {
  List<ChatThread> _threads = [];
  final Map<String, String> _names = {};
  final Map<String, PresenceKind> _presence = {};
  bool _loading = false;
  bool _searchOpen = false;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String? _selectedFolderId;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(chatRepositoryProvider);
      final list = await repo.listMyThreads(limit: 20);
      if (!mounted) return;
      setState(() => _threads = list);

      for (final t in list) {
        repo.displayNameFor(t.otherAuthId).then((n) {
          if (!mounted) return;
          setState(() => _names[t.otherAuthId] = n);
        });
        sl<ProfileRepository>().presenceFor(t.otherAuthId).then((p) {
          if (!mounted) return;
          setState(() {
            _presence[t.otherAuthId] = PresenceKind.resolve(
              presenceStatus: p.presenceStatus,
              lastActiveAt: p.lastActiveAt,
            );
          });
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
    ).then((_) => _refresh());
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final folders = ref.watch(chatFoldersProvider);

    return PopScope(
      canPop: !_searchOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _searchOpen) {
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
        child: Column(
          children: [
            // Header with Search icon and New Message icon (refresh & notification removed)
            AmoraLivHeader(
              title: 'Your',
              accentWord: 'Chats',
              accentColor: AppColors.brandPink,
              subtitle: 'Conversations you have started.',
              actions: [
                AmoraLivIconButton(
                  icon: LucideIcons.search,
                  tint: _searchOpen ? AppColors.brandIndigo : AppColors.brandPink,
                  tooltip: 'Search creators',
                  onPressed: () {
                    setState(() {
                      _searchOpen = !_searchOpen;
                      if (!_searchOpen) {
                        _searchCtrl.clear();
                        _searchQuery = '';
                      }
                    });
                  },
                ),
                AmoraLivIconButton(
                  icon: Icons.person_add_alt_1_rounded,
                  tint: AppColors.brandPink,
                  tooltip: 'Chat requests',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ChatRequestsScreen(),
                      ),
                    ).then((_) => _refresh());
                  },
                ),
                AmoraLivIconButton(
                  icon: LucideIcons.squarePen,
                  tint: AppColors.brandPink,
                  tooltip: 'New message',
                  onPressed: () async {
                    final createdFolderId =
                        await Navigator.of(context).push<String>(
                      MaterialPageRoute(
                        builder: (_) => const NewMessageScreen(),
                      ),
                    );
                    if (!mounted) return;
                    await _refresh();
                    if (!mounted) return;
                    if (createdFolderId != null && createdFolderId.isNotEmpty) {
                      setState(() {
                        _searchOpen = false;
                        _selectedFolderId = createdFolderId;
                      });
                    }
                  },
                ),
              ],
            ),

            // Inline Search Bar when search icon is clicked (consistent with Manage Admins)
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
                          onChanged: (v) => setState(() => _searchQuery = v.trim()),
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

            // Folder Filter Pills (if user created custom lists/folders)
            if (folders.isNotEmpty && !_searchOpen)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 34,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _folderChip(
                            label: 'All Chats',
                            isSelected: _selectedFolder(folders) == null,
                            onTap: () => setState(() => _selectedFolderId = null),
                            vox: vox,
                          ),
                          const SizedBox(width: 8),
                          for (final f in folders)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _folderChip(
                                label: f.name,
                                isSelected: _selectedFolder(folders)?.id == f.id,
                                onTap: () => setState(() => _selectedFolderId = f.id),
                                vox: vox,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (_selectedFolder(folders) case final selected?)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${selected.name} · ${selected.chatUserIds.length} ${selected.chatUserIds.length == 1 ? 'person' : 'people'}',
                                style: TextStyle(
                                  color: vox.muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => showAddFolderMembersSheet(
                                context,
                                title: 'Add to "${selected.name}"',
                                confirmLabel: 'Save',
                                initialSelectedIds: selected.chatUserIds.toSet(),
                                onSelected: (picked) {
                                  ref
                                      .read(chatFoldersProvider.notifier)
                                      .updateFolderMembers(
                                        selected.id,
                                        picked.map((c) => c.id).toList(),
                                      );
                                },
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
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ChatFolderDetailScreen(
                                      folderId: selected.id,
                                    ),
                                  ),
                                );
                              },
                              icon: Icon(Icons.more_horiz, size: 19, color: vox.muted),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

            // Main Content Area
            Expanded(
              child: _searchOpen
                  ? _buildSearchResults(vox)
                  : RefreshIndicator(
                      onRefresh: _refresh,
                      child: _loading && _threads.isEmpty
                          ? const AmoraLivListShimmer()
                          : _getDisplayThreads(folders).isEmpty
                              ? LayoutBuilder(
                                  builder: (context, constraints) =>
                                      SingleChildScrollView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minHeight: constraints.maxHeight,
                                      ),
                                      child: Center(
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 420,
                                          ),
                                          child: Builder(
                                            builder: (context) {
                                              final selected =
                                                  _selectedFolder(folders);
                                              return AmoraLivEmptyState(
                                                icon: LucideIcons.messageCircle,
                                                color: AppColors.brandPink,
                                                title: selected != null
                                                    ? 'No one in "${selected.name}" yet'
                                                    : 'No conversations yet',
                                                subtitle: selected != null
                                                    ? 'Add others to this folder to organize your conversations.'
                                                    : 'When you start chatting with someone, threads will show up here.',
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                                  itemCount: _getDisplayThreads(folders).length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (_, i) =>
                                      _threadCard(_getDisplayThreads(folders)[i], vox),
                                ),
                    ),
            ),
          ],
        ),
      ),
    ),
    );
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
    return [
      for (final userId in folder.chatUserIds)
        byOtherId[userId] ??
            ChatThread(
              id: 'folder_member_$userId',
              boyId: 'my_auth_id',
              girlId: userId,
              otherAuthId: userId,
              lastMessagePreview: 'Tap to start a conversation',
              lastMessageAt: null,
              unread: 0,
            ),
    ];
  }

  Widget _folderChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required AmoraLivColors vox,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.brandPink
              : vox.inputFill,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: isSelected ? AppColors.brandPink : vox.border,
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
            final name = _names[t.otherAuthId]?.toLowerCase() ?? '';
            final prev = t.lastMessagePreview?.toLowerCase() ?? '';
            final q = _searchQuery.toLowerCase();
            return name.contains(q) || prev.contains(q);
          }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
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

        // Creators Cards
        if (matchingCreators.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'No creators matching "$_searchQuery"',
              style: TextStyle(color: vox.muted, fontSize: 13),
            ),
          )
        else
          for (final creator in matchingCreators.take(6))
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
          const SizedBox(height: 18),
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
              child: _threadCard(t, vox),
            ),
        ],
      ],
    );
  }

  Widget _threadCard(ChatThread t, AmoraLivColors vox) {
    final displayName = _names[t.otherAuthId] ?? ChatRepository.nameFor(t.otherAuthId);
    final isOnline = ChatRepository.isUserOnline(t.otherAuthId);
    final presence = isOnline ? PresenceKind.online : (_presence[t.otherAuthId] ?? PresenceKind.offline);
    final avatarUrl = ChatRepository.avatarForMock(t.otherAuthId);
    final assetAvatar = ChatRepository.assetAvatarFor(t.otherAuthId);

    Widget? avatarFallback;
    if (assetAvatar != null && assetAvatar.isNotEmpty) {
      avatarFallback = Image.asset(assetAvatar, fit: BoxFit.cover);
    }

    final isLive = ChatRepository.isUserLive(t.otherAuthId);

    return AmoraLivCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(
            builder: (_) => ChatThreadScreen(
              otherAuthId: t.otherAuthId,
              otherDisplayName: displayName,
            ),
          ))
          .then((_) => _refresh()),
      child: Row(
        children: [
          PresenceAvatar(
            size: 48,
            displayName: displayName,
            imageUrl: avatarUrl,
            fallback: avatarFallback,
            presence: presence,
            isLive: isLive,
          ),
          const SizedBox(width: 12),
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
                    fontSize: 15,
                    letterSpacing: -0.2,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  t.lastMessagePreview ?? 'No messages yet',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: t.unread > 0 ? vox.ink : vox.muted,
                    fontSize: 13,
                    fontWeight:
                        t.unread > 0 ? FontWeight.w700 : FontWeight.w500,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (t.lastMessageAt != null)
                Text(
                  timeago.format(t.lastMessageAt!, locale: 'en_short'),
                  style: TextStyle(
                    color: vox.subtle,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (t.unread > 0) ...[
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.brandPink,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${t.unread}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
