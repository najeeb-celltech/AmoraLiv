import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../data/chat_repository.dart';
import 'chat_folder_detail_screen.dart';
import 'chat_providers.dart';
import 'chat_thread_screen.dart';
import 'create_new_list_screen.dart';
import 'invite_friend_sheet.dart';
import 'new_group_screen.dart';

class NewMessageScreen extends ConsumerStatefulWidget {
  const NewMessageScreen({super.key});

  @override
  ConsumerState<NewMessageScreen> createState() => _NewMessageScreenState();
}

class _NewMessageScreenState extends ConsumerState<NewMessageScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() => _query = _searchCtrl.text.trim());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openChatWith(ChatCreatorItem creator) {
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
    );
  }

  void _showPremiumMessageInfo() {
    final vox = context.amoraliv;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        decoration: BoxDecoration(
          color: vox.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: vox.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.brandPink, AppColors.brandIndigo],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(CupertinoIcons.gift_fill, color: Colors.white, size: 28),
              ),
              const SizedBox(height: 14),
              Text(
                'Premium Messages',
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: vox.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Send highlighted messages with coin attachments directly to your favorite creators to get noticed instantly.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: vox.muted, height: 1.4),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFA22CC),
                        Color(0xFF936CE0),
                        Color(0xFF34ACEA),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x4DFA22CC),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: const Text(
                      'Got It',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto',
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openCreateNewList() async {
    final created = await Navigator.of(context).push<ChatFolder>(
      MaterialPageRoute(builder: (_) => const CreateNewListScreen()),
    );
    if (!mounted) return;
    if (created != null && Navigator.of(context).canPop()) {
      FocusManager.instance.primaryFocus?.unfocus();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop(created.id);
        }
      });
    }
  }

  void _openFolderDetail(ChatFolder folder) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatFolderDetailScreen(folderId: folder.id),
      ),
    );
  }

  void _addOthersToFolder(ChatFolder folder) {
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

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final folders = ref.watch(chatFoldersProvider);
    final allCreators = defaultChatCreators;
    final filtered = _query.isEmpty
        ? allCreators
        : allCreators
            .where((c) => c.name.toLowerCase().contains(_query.toLowerCase()) ||
                c.bio.toLowerCase().contains(_query.toLowerCase()))
            .toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leadingWidth: amoraAppBarLeadingWidth(context),
        leading: AmoraLivBackButton(),
        title: Text(
          'New Message',
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: vox.ink,
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Input Row (consistent with Manage Admins page)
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
                        textAlignVertical: TextAlignVertical.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontFamily: 'Roboto',
                          color: context.isDark ? Colors.white : const Color(0xFF1E1E1E),
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Search',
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
                    if (_query.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchCtrl.clear();
                          setState(() {
                            _query = '';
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

            // Content List
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  // Action menu items (shown when not actively searching)
                  if (_query.isEmpty) ...[
                    _actionRow(
                      icon: LucideIcons.userPlus,
                      title: 'Invite Friend',
                      onTap: () => shareInviteFriends(context),
                    ),
                    _actionRow(
                      icon: LucideIcons.users,
                      title: 'New Group',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const NewGroupScreen()),
                      ),
                    ),
                    _actionRow(
                      icon: CupertinoIcons.gift_fill,
                      title: 'Premium Message',
                      onTap: _showPremiumMessageInfo,
                    ),
                    _actionRow(
                      icon: LucideIcons.folder,
                      title: 'New Folder',
                      onTap: _openCreateNewList,
                    ),
                    if (folders.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                        child: Text(
                          'Folders',
                          style: TextStyle(
                            color: vox.muted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      for (final folder in folders)
                        _folderRow(folder, vox),
                    ],
                    const SizedBox(height: 12),
                  ],

                  // Creators list matching Image 1
                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Text(
                          'No creators found for "$_query"',
                          style: TextStyle(color: vox.muted, fontSize: 14),
                        ),
                      ),
                    )
                  else
                    for (final creator in filtered)
                      _creatorRow(creator, vox),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _folderRow(ChatFolder folder, AmoraLivColors vox) {
    final count = folder.chatUserIds.length;
    final subtitle = count == 0
        ? 'No people added yet'
        : '$count ${count == 1 ? 'person' : 'people'}';
    return InkWell(
      onTap: () => _openFolderDetail(folder),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.brandPink.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.folder,
                color: AppColors.brandPink,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    folder.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: vox.ink,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: vox.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () => _addOthersToFolder(folder),
              icon: const Icon(
                LucideIcons.userPlus,
                size: 16,
                color: AppColors.brandPink,
              ),
              label: const Text(
                'Add',
                style: TextStyle(
                  color: AppColors.brandPink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionRow({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        child: Row(
          children: [
            Icon(
              icon,
              color: AppColors.brandPink,
              size: 22,
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.brandPink,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _creatorRow(ChatCreatorItem creator, AmoraLivColors vox) {
    return InkWell(
      onTap: () => _openChatWith(creator),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            // Avatar
            Stack(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: vox.border,
                      width: 1.0,
                    ),
                  ),
                  child: ClipOval(
                    child: creator.assetAvatar != null
                        ? Image.asset(creator.assetAvatar!, fit: BoxFit.cover)
                        : (creator.avatarUrl != null && creator.avatarUrl!.isNotEmpty
                            ? Image.network(creator.avatarUrl!, fit: BoxFit.cover)
                            : Container(
                                color: AppColors.brandPink.withValues(alpha: 0.15),
                                alignment: Alignment.center,
                                child: Text(
                                  creator.name.isNotEmpty ? creator.name[0].toUpperCase() : '?',
                                  style: const TextStyle(
                                    color: AppColors.brandPink,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              )),
                  ),
                ),
                if (creator.isOnline)
                  Positioned(
                    right: 1,
                    bottom: 1,
                    child: Container(
                      width: 12,
                      height: 12,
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
            const SizedBox(width: 14),

            // Creator Name
            Expanded(
              child: Text(
                creator.name,
                style: TextStyle(
                  color: vox.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
            ),

            // Trailing Message Icon Button matching reference Image 1
            IconButton(
              icon: Icon(
                LucideIcons.messageCircle,
                size: 22,
                color: vox.ink.withValues(alpha: 0.8),
              ),
              onPressed: () => _openChatWith(creator),
            ),
          ],
        ),
      ),
    );
  }
}
