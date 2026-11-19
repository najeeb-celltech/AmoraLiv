import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../data/chat_repository.dart';
import 'chat_providers.dart';
import 'chat_thread_screen.dart';
import 'create_new_list_screen.dart';

/// Prompts to rename an existing chat folder using consistent 12-char validation.
Future<void> showRenameFolderDialog(
  BuildContext context,
  WidgetRef ref,
  ChatFolder folder,
) async {
  final newName = await showDialog<String>(
    context: context,
    builder: (_) => _RenameFolderDialog(initialName: folder.name),
  );
  if (newName != null && newName.isNotEmpty) {
    ref.read(chatFoldersProvider.notifier).renameFolder(folder.id, newName);
  }
}

class _RenameFolderDialog extends StatefulWidget {
  final String initialName;
  const _RenameFolderDialog({required this.initialName});

  @override
  State<_RenameFolderDialog> createState() => _RenameFolderDialogState();
}

class _RenameFolderDialogState extends State<_RenameFolderDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return AlertDialog(
      backgroundColor: vox.card,
      title: Text(
        'Rename List',
        style: TextStyle(color: vox.ink, fontWeight: FontWeight.w800),
      ),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        maxLength: 12,
        style: TextStyle(color: vox.ink, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          hintText: 'List Name',
          hintStyle: TextStyle(color: vox.muted),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.brandPink, width: 1.5),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: vox.border),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel', style: TextStyle(color: vox.muted)),
        ),
        TextButton(
          onPressed: () {
            final trimmed = _ctrl.text.trim();
            if (trimmed.isNotEmpty) Navigator.pop(context, trimmed);
          },
          child: const Text(
            'Save',
            style: TextStyle(
              color: AppColors.brandPink,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

/// Prompts before deleting a custom chat folder; returns true if deleted.
Future<bool> confirmDeleteFolderDialog(
  BuildContext context,
  WidgetRef ref,
  ChatFolder folder,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final vox = ctx.amoraliv;
      return AlertDialog(
        backgroundColor: vox.card,
        title: Text(
          'Delete "${folder.name}"?',
          style: TextStyle(color: vox.ink, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Your chat history stays intact. Only this list will be removed.',
          style: TextStyle(color: vox.muted, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: vox.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(
                color: Color(0xFFEF4444),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      );
    },
  );
  if (confirmed == true) {
    ref.read(chatFoldersProvider.notifier).removeFolder(folder.id);
    return true;
  }
  return false;
}

/// Manages members inside an existing folder and lets the user chat with them.
class ChatFolderDetailScreen extends ConsumerStatefulWidget {
  final String folderId;

  const ChatFolderDetailScreen({super.key, required this.folderId});

  @override
  ConsumerState<ChatFolderDetailScreen> createState() =>
      _ChatFolderDetailScreenState();
}

class _ChatFolderDetailScreenState
    extends ConsumerState<ChatFolderDetailScreen> {
  List<ChatCreatorItem> _knownUsers = const [];

  @override
  void initState() {
    super.initState();
    _loadKnownUsers();
  }

  Future<void> _loadKnownUsers() async {
    ChatRepository? repo;
    try {
      repo = ref.read(chatRepositoryProvider);
    } catch (_) {
      repo = sl.isRegistered<ChatRepository>() ? sl<ChatRepository>() : null;
    }
    final loaded = await loadFolderSelectableUsers(repo);
    if (!mounted) return;
    setState(() => _knownUsers = loaded);
  }

  void _openAddOthers(ChatFolder folder) {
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

  void _openChatWith(ChatCreatorItem item) {
    ChatRepository.registerChatPeer(
      authId: item.id,
      displayName: item.name,
      avatarUrl: item.avatarUrl,
      assetAvatar: item.assetAvatar,
      isOnline: item.isOnline,
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatThreadScreen(
          otherAuthId: item.id,
          otherDisplayName: item.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final folders = ref.watch(chatFoldersProvider);
    final folder = folders.firstWhere(
      (f) => f.id == widget.folderId,
      orElse: () => const ChatFolder(id: '', name: '', chatUserIds: []),
    );

    if (folder.id.isEmpty) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          elevation: 0,
          leadingWidth: amoraAppBarLeadingWidth(context),
          leading: AmoraLivBackButton(),
        ),
        body: const SizedBox.shrink(),
      );
    }

    final members = [
      for (final id in folder.chatUserIds)
        resolveChatUserItem(id, knownUsers: _knownUsers),
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leadingWidth: amoraAppBarLeadingWidth(context),
        leading: AmoraLivBackButton(),
        title: Text(
          folder.name,
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: vox.ink,
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: false,
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.more_horiz, color: vox.ink),
            color: vox.card,
            onSelected: (action) async {
              if (action == 'rename') {
                await showRenameFolderDialog(context, ref, folder);
              } else if (action == 'delete') {
                final deleted =
                    await confirmDeleteFolderDialog(context, ref, folder);
                if (deleted && context.mounted) {
                  Navigator.of(context).pop();
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'rename',
                child: Row(
                  children: [
                    Icon(LucideIcons.pencil, size: 17, color: vox.ink),
                    const SizedBox(width: 10),
                    Text('Rename list', style: TextStyle(color: vox.ink)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(LucideIcons.trash2, size: 17, color: Color(0xFFEF4444)),
                    SizedBox(width: 10),
                    Text(
                      'Delete folder',
                      style: TextStyle(color: Color(0xFFEF4444)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: InkWell(
                onTap: () => _openAddOthers(folder),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.userPlus,
                        color: AppColors.brandPink,
                        size: 21,
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          'Add others to folder',
                          style: TextStyle(
                            color: AppColors.brandPink,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${members.length} ${members.length == 1 ? 'person' : 'people'}',
                        style: TextStyle(
                          color: vox.muted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: members.isEmpty
                  ? LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: AmoraLivEmptyState(
                                icon: LucideIcons.folderOpen,
                                color: AppColors.brandPink,
                                title: 'No one in "${folder.name}" yet',
                                subtitle:
                                    'Add chats or creators so you can find them quickly here.',
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: members.length,
                      itemBuilder: (context, index) {
                        final item = members[index];
                        return InkWell(
                          onTap: () => _openChatWith(item),
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 4,
                            ),
                            child: Row(
                              children: [
                                FolderMemberAvatar(
                                  item: item,
                                  radius: 23,
                                  showOnlineDot: true,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: vox.ink,
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.bio,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: vox.muted,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Open chat',
                                  icon: Icon(
                                    LucideIcons.messageCircle,
                                    size: 20,
                                    color: vox.ink.withValues(alpha: 0.78),
                                  ),
                                  onPressed: () => _openChatWith(item),
                                ),
                                IconButton(
                                  tooltip: 'Remove from folder',
                                  icon: Icon(
                                    LucideIcons.x,
                                    size: 18,
                                    color: vox.muted,
                                  ),
                                  onPressed: () => ref
                                      .read(chatFoldersProvider.notifier)
                                      .removeMemberFromFolder(
                                        folder.id,
                                        item.id,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
