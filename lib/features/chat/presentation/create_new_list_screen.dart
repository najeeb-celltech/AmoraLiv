import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import 'chat_providers.dart';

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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddChatsPickerSheet(
        initialSelectedIds: _selectedChats.map((c) => c.id).toSet(),
        onSelected: (List<ChatCreatorItem> picked) {
          setState(() {
            _selectedChats.clear();
            _selectedChats.addAll(picked);
          });
        },
      ),
    );
  }

  void _createList() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a list name'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    ref.read(chatFoldersProvider.notifier).addFolder(
          name,
          _selectedChats.map((c) => c.id).toList(),
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('List "$name" created successfully!'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );

    Navigator.pop(context);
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
            fontFamily: 'Outfit',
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
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundImage: chat.assetAvatar != null
                                        ? AssetImage(chat.assetAvatar!) as ImageProvider
                                        : null,
                                    child: chat.assetAvatar == null
                                        ? Text(
                                            chat.name.isNotEmpty
                                                ? chat.name[0].toUpperCase()
                                                : '?',
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          )
                                        : null,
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
                        fontFamily: 'Outfit',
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

class _AddChatsPickerSheet extends StatefulWidget {
  final Set<String> initialSelectedIds;
  final ValueChanged<List<ChatCreatorItem>> onSelected;

  const _AddChatsPickerSheet({
    required this.initialSelectedIds,
    required this.onSelected,
  });

  @override
  State<_AddChatsPickerSheet> createState() => _AddChatsPickerSheetState();
}

class _AddChatsPickerSheetState extends State<_AddChatsPickerSheet> {
  late Set<String> _selectedIds;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _selectedIds = Set.from(widget.initialSelectedIds);
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final all = defaultChatCreators;
    final filtered = _search.trim().isEmpty
        ? all
        : all.where((c) => c.name.toLowerCase().contains(_search.toLowerCase())).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: vox.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
                    'Select Chats',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: vox.ink,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final picked = all.where((c) => _selectedIds.contains(c.id)).toList();
                    widget.onSelected(picked);
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'Done',
                    style: TextStyle(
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: vox.inputFill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: vox.border),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Icon(LucideIcons.search, size: 16, color: vox.muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v),
                      style: TextStyle(fontSize: 14, color: vox.ink),
                      decoration: InputDecoration(
                        hintText: 'Search chats...',
                        hintStyle: TextStyle(fontSize: 14, color: vox.muted),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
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
                  leading: CircleAvatar(
                    radius: 20,
                    backgroundImage: item.assetAvatar != null
                        ? AssetImage(item.assetAvatar!) as ImageProvider
                        : null,
                    child: item.assetAvatar == null
                        ? Text(
                            item.name.isNotEmpty ? item.name[0].toUpperCase() : '?',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          )
                        : null,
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
    );
  }
}
