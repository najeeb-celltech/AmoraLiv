import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ManagedAdmin {
  final String id;
  final String name;
  final String avatarAsset;
  final bool isShieldActive;
  final String? handle;
  final DateTime? addedAt;

  const ManagedAdmin({
    required this.id,
    required this.name,
    required this.avatarAsset,
    this.isShieldActive = true,
    this.handle,
    this.addedAt,
  });

  ManagedAdmin copyWith({
    String? id,
    String? name,
    String? avatarAsset,
    bool? isShieldActive,
    String? handle,
    DateTime? addedAt,
  }) {
    return ManagedAdmin(
      id: id ?? this.id,
      name: name ?? this.name,
      avatarAsset: avatarAsset ?? this.avatarAsset,
      isShieldActive: isShieldActive ?? this.isShieldActive,
      handle: handle ?? this.handle,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'avatarAsset': avatarAsset,
        'isShieldActive': isShieldActive,
        'handle': handle,
        'addedAt': addedAt?.toIso8601String(),
      };

  factory ManagedAdmin.fromJson(Map<String, dynamic> json) => ManagedAdmin(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? 'Admin',
        avatarAsset:
            json['avatarAsset'] as String? ?? 'assets/images/admin_1.png',
        isShieldActive: json['isShieldActive'] as bool? ?? true,
        handle: json['handle'] as String?,
        addedAt: json['addedAt'] != null
            ? DateTime.tryParse(json['addedAt'] as String)
            : null,
      );
}

class ManagedAdminsNotifier extends StateNotifier<List<ManagedAdmin>> {
  static const _key = 'amoraliv_managed_admins';

  static final List<ManagedAdmin> _defaultAdmins = [
    const ManagedAdmin(
      id: 'admin_1',
      name: 'Admin1',
      avatarAsset: 'assets/images/admin_1.png',
      isShieldActive: true,
    ),
    const ManagedAdmin(
      id: 'admin_2',
      name: 'Admin2',
      avatarAsset: 'assets/images/admin_2.png',
      isShieldActive: true,
    ),
    const ManagedAdmin(
      id: 'admin_3',
      name: 'Admin3',
      avatarAsset: 'assets/images/admin_3.png',
      isShieldActive: true,
    ),
    const ManagedAdmin(
      id: 'admin_4',
      name: 'Admin4',
      avatarAsset: 'assets/images/admin_4.png',
      isShieldActive: true,
    ),
    const ManagedAdmin(
      id: 'admin_5',
      name: 'Admin5',
      avatarAsset: 'assets/images/admin_5.png',
      isShieldActive: true,
    ),
  ];

  ManagedAdminsNotifier() : super(_defaultAdmins) {
    _hydrate();
  }

  Future<void> _hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_key);
      if (list != null && list.isNotEmpty) {
        final parsed = list
            .map((item) {
              try {
                return ManagedAdmin.fromJson(
                    jsonDecode(item) as Map<String, dynamic>);
              } catch (_) {
                return null;
              }
            })
            .whereType<ManagedAdmin>()
            .toList();
        if (parsed.isNotEmpty) {
          state = parsed;
        }
      }
    } catch (_) {}
  }

  Future<void> addAdmin(ManagedAdmin admin) async {
    if (admin.id.isEmpty) return;
    final index = state.indexWhere((a) => a.id == admin.id);
    if (index >= 0) {
      final updated = List<ManagedAdmin>.from(state);
      updated[index] = updated[index].copyWith(
        isShieldActive: true,
        name: admin.name.isNotEmpty ? admin.name : updated[index].name,
        avatarAsset: admin.avatarAsset.isNotEmpty
            ? admin.avatarAsset
            : updated[index].avatarAsset,
      );
      state = updated;
    } else {
      state = [admin, ...state];
    }
    await _persist();
  }

  Future<void> toggleShield(String adminId) async {
    final updated = state.map((a) {
      if (a.id == adminId) {
        return a.copyWith(isShieldActive: !a.isShieldActive);
      }
      return a;
    }).toList();
    state = updated;
    await _persist();
  }

  Future<void> removeAdmin(String adminId) async {
    state = state.where((a) => a.id != adminId).toList();
    await _persist();
  }

  bool isAdmin(String adminId) {
    return state.any((a) => a.id == adminId && a.isShieldActive);
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stringList = state.map((a) => jsonEncode(a.toJson())).toList();
      await prefs.setStringList(_key, stringList);
    } catch (_) {}
  }
}

final managedAdminsProvider =
    StateNotifierProvider<ManagedAdminsNotifier, List<ManagedAdmin>>(
  (ref) => ManagedAdminsNotifier(),
);
