import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../data/chat_repository.dart';
import 'chat_providers.dart';

/// Opens a bottom sheet to select existing chats or creators to include in a folder.
Future<void> showAddFolderMembersSheet(
  BuildContext context, {
  Set<String> initialSelectedIds = const {},
  Set<String> excludedIds = const {},
  required ValueChanged<List<ChatCreatorItem>> onSelected,
  String title = 'Select Chats',
  String confirmLabel = 'Done',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddChatsPickerSheet(
      initialSelectedIds: initialSelectedIds,
      excludedIds: excludedIds,
      onSelected: onSelected,
      title: title,
      confirmLabel: confirmLabel,
    ),
  );
}

/// Shared avatar widget for folder pickers and folder member rows.
class FolderMemberAvatar extends StatelessWidget {
  final ChatCreatorItem item;
  final double radius;
  final bool showOnlineDot;

  const FolderMemberAvatar({
    super.key,
    required this.item,
    this.radius = 20,
    this.showOnlineDot = false,
  });

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final size = radius * 2;
    Widget image;
    if (item.assetAvatar != null && item.assetAvatar!.isNotEmpty) {
      image = Image.asset(
        item.assetAvatar!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _monogram(vox, size),
      );
    } else if (item.avatarUrl != null && item.avatarUrl!.isNotEmpty) {
      image = CachedNetworkImage(
        imageUrl: item.avatarUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, _) => _monogram(vox, size),
        errorWidget: (_, _, _) => _monogram(vox, size),
      );
    } else {
      image = _monogram(vox, size);
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: vox.border, width: 1.0),
          ),
          child: ClipOval(child: image),
        ),
        if (showOnlineDot && item.isOnline)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: radius * 0.55,
              height: radius * 0.55,
              decoration: BoxDecoration(
                color: const Color(0xFF00E676),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  width: 1.8,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _monogram(AmoraLivColors vox, double size) {
    final initial =
        item.name.trim().isNotEmpty ? item.name.trim()[0].toUpperCase() : '?';
    return Container(
      width: size,
      height: size,
      color: AppColors.brandPink.withValues(alpha: 0.14),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: AppColors.brandPink,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.4,
        ),
      ),
    );
  }
}

class CreateNewListScreen extends ConsumerStatefulWidget {
  const CreateNewListScreen({super.key});

  @override
  ConsumerState<CreateNewListScreen> createState() => _CreateNewListScreenState();
}

class _CreateNewListScreenState extends ConsumerState<CreateNewListScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final List<ChatCreatorItem> _selectedChats = [];

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _openAddChatsPicker() {
    showAddFolderMembersSheet(
      context,
      excludedIds: _selectedChats.map((c) => c.id).toSet(),
      onSelected: (List<ChatCreatorItem> picked) {
        setState(() {
          for (final item in picked) {
            if (!_selectedChats.any((c) => c.id == item.id)) {
              _selectedChats.add(item);
            }
          }
        });
      },
    );
  }

  void _createList() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a list name'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final created = ref.read(chatFoldersProvider.notifier).addFolder(
          name,
          _selectedChats.map((c) => c.id).toList(),
        );

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('List "$name" created successfully!'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );

    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.pop<ChatFolder>(context, created);
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final count = _nameCtrl.text.length;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leadingWidth: amoraAppBarLeadingWidth(context),
        leading: AmoraLivBackButton(),
        title: Text(
          'Create New List',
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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // List Name Label
                      Text(
                        'List Name',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: vox.ink,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Text Field
                      TextField(
                        controller: _nameCtrl,
                        maxLength: 12,
                        buildCounter: (
                          _, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) =>
                            null, // Custom positioned counter below
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: vox.ink,
                        ),
                        decoration: InputDecoration(
                          hintText: 'List Name',
                          hintStyle: TextStyle(
                            color: vox.muted,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                          filled: true,
                          fillColor: vox.card,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: vox.border, width: 1.2),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: vox.border, width: 1.2),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.brandPink,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),

                      // Counter (e.g. "0/12")
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4, right: 4),
                          child: Text(
                            '$count/12',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: vox.muted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Included chats Label
                      Text(
                        'Included chats',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: vox.ink,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // + Add Chats button
                      InkWell(
                        onTap: _openAddChatsPicker,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(
                                LucideIcons.plus,
                                color: AppColors.brandPink,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Add Chats',
                                style: TextStyle(
                                  color: AppColors.brandPink,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Selected Chats List
                      if (_selectedChats.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        for (final chat in _selectedChats)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: vox.inputFill,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: vox.border),
                              ),
                              child: Row(
                                children: [
                                  FolderMemberAvatar(
                                    item: chat,
                                    radius: 18,
                                    showOnlineDot: true,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      chat.name,
                                      style: TextStyle(
                                        color: vox.ink,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(LucideIcons.x, size: 16, color: vox.muted),
                                    onPressed: () {
                                      setState(() {
                                        _selectedChats.removeWhere((c) => c.id == chat.id);
                                      });
                                    },
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),

              // Bottom Full-width Button (consistent with app buttons)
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
                    onPressed: _createList,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: const Text(
                      'Create New List',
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
}

class _AddChatsPickerSheet extends ConsumerStatefulWidget {
  final Set<String> initialSelectedIds;
  final Set<String> excludedIds;
  final ValueChanged<List<ChatCreatorItem>> onSelected;
  final String title;
  final String confirmLabel;

  const _AddChatsPickerSheet({
    required this.initialSelectedIds,
    required this.excludedIds,
    required this.onSelected,
    required this.title,
    required this.confirmLabel,
  });

  @override
  ConsumerState<_AddChatsPickerSheet> createState() => _AddChatsPickerSheetState();
}

class _AddChatsPickerSheetState extends ConsumerState<_AddChatsPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  late Set<String> _selectedIds;
  String _search = '';
  List<ChatCreatorItem> _allUsers = const [];

  Set<String> get _hiddenIds => {...widget.excludedIds, 'mock_amora'};

  @override
  void initState() {
    super.initState();
    final hidden = _hiddenIds;
    _selectedIds = {
      for (final id in widget.initialSelectedIds)
        if (!hidden.contains(id)) id,
    };
    // Start with immediate defaults so first frame is never empty, then merge recent threads.
    _allUsers = [
      for (final u in [...defaultChatCreators, ...suggestedFolderCreators])
        if (!hidden.contains(u.id)) u,
    ];
    _loadUsers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    ChatRepository? repo;
    try {
      repo = ref.read(chatRepositoryProvider);
    } catch (_) {
      repo = sl.isRegistered<ChatRepository>() ? sl<ChatRepository>() : null;
    }
    final hidden = _hiddenIds;
    final loaded = (await loadFolderSelectableUsers(repo))
        .where((u) => !hidden.contains(u.id))
        .toList();
    final seenIds = loaded.map((u) => u.id).toSet();
    final merged = [
      ...loaded,
      for (final selectedId in _selectedIds)
        if (!seenIds.contains(selectedId) && !hidden.contains(selectedId))
          resolveChatUserItem(selectedId),
    ];
    if (!mounted) return;
    setState(() => _allUsers = merged);
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final hidden = _hiddenIds;
    final all = _allUsers.where((u) => !hidden.contains(u.id)).toList();
    final filtered = _search.trim().isEmpty
        ? all
        : all
            .where((c) =>
                c.name.toLowerCase().contains(_search.toLowerCase()) ||
                c.bio.toLowerCase().contains(_search.toLowerCase()))
            .toList();

    final size = MediaQuery.sizeOf(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight =
        (size.height - bottomInset - 48).clamp(240.0, size.height * 0.78);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: availableHeight,
        child: Material(
          color: vox.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: vox.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: vox.ink,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        final byId = {for (final u in all) u.id: u};
                        final picked = [
                          for (final id in _selectedIds)
                            byId[id] ?? resolveChatUserItem(id),
                        ];
                        for (final item in picked) {
                          ChatRepository.registerChatPeer(
                            authId: item.id,
                            displayName: item.name,
                            avatarUrl: item.avatarUrl,
                            assetAvatar: item.assetAvatar,
                            isOnline: item.isOnline,
                          );
                        }
                        FocusManager.instance.primaryFocus?.unfocus();
                        widget.onSelected(picked);
                        Navigator.pop(context);
                      },
                  child: Text(
                    widget.confirmLabel,
                    style: const TextStyle(
                      color: AppColors.brandPink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: context.isDark ? const Color(0xFF121212) : Colors.white,
                borderRadius: BorderRadius.circular(23),
                border: Border.all(
                  color: context.isDark
                      ? const Color(0xFF262626)
                      : const Color(0xFFE5E7EB),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.search,
                    size: 20,
                    color: Color(0xFF9CA3AF),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _search = v),
                      textAlignVertical: TextAlignVertical.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontFamily: 'Roboto',
                        color: vox.ink,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Search chats or creators...',
                        hintStyle: TextStyle(
                          fontSize: 15,
                          fontFamily: 'Roboto',
                          color: Color(0xFF9CA3AF),
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        filled: false,
                        isCollapsed: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  if (_search.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchCtrl.clear();
                        setState(() => _search = '');
                      },
                      child: const Icon(
                        Icons.close_rounded,
                        size: 19,
                        color: Color(0xFF9E9E9E),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        all.isEmpty
                            ? 'Everyone available is already in this folder'
                            : 'No chats or creators found for "${_search.trim()}"',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: vox.muted, fontSize: 14),
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: filtered.length,
              itemBuilder: (context, i) {
                final item = filtered[i];
                final isSelected = _selectedIds.contains(item.id);
                return ListTile(
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedIds.remove(item.id);
                      } else {
                        _selectedIds.add(item.id);
                      }
                    });
                  },
                  leading: FolderMemberAvatar(
                    item: item,
                    radius: 20,
                    showOnlineDot: true,
                  ),
                  title: Text(
                    item.name,
                    style: TextStyle(
                      color: vox.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    item.bio,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: vox.muted, fontSize: 12),
                  ),
                  trailing: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? AppColors.brandPink : Colors.transparent,
                      border: Border.all(
                        color: isSelected ? AppColors.brandPink : vox.muted,
                        width: 1.5,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(LucideIcons.check, size: 15, color: Colors.white)
                        : null,
                  ),
                );
              },
            ),
          ),
        ],
        ),
      ),
      ),
    );
  }
}
