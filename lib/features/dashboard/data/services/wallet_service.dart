import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doan_appqlthuchi/core/services/cloud_sync_service.dart';
import 'package:doan_appqlthuchi/core/services/user_session_service.dart';
import '../models/wallet_model.dart';

class WalletService {
  static final WalletService _instance = WalletService._internal();
  factory WalletService() => _instance;
  WalletService._internal() {
    loadWallets();
  }

  String get _storageKey => UserSessionService().userKey('app_wallets_list');
  final ValueNotifier<List<WalletModel>> walletsNotifier =
      ValueNotifier<List<WalletModel>>([]);

  List<WalletModel> get wallets => walletsNotifier.value;

  Future<void> loadWallets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cloudDoc = await CloudSyncService().loadUserDoc('wallets');
      if (cloudDoc != null && cloudDoc['items'] is List) {
        final list = (cloudDoc['items'] as List)
            .map((e) => WalletModel.fromMap(e as Map<String, dynamic>))
            .toList();
        walletsNotifier.value = list;
        await prefs.setString(
            _storageKey, jsonEncode(list.map((e) => e.toMap()).toList()));
        return;
      }

      final String? jsonStr = prefs.getString(_storageKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        final list = decoded
            .map((e) => WalletModel.fromMap(e as Map<String, dynamic>))
            .toList();
        walletsNotifier.value = list;
        await CloudSyncService().saveUserDoc(
            'wallets', {'items': list.map((e) => e.toMap()).toList()});
        return;
      }
    } catch (e) {
      debugPrint('Error loading wallets: $e');
    }

    // Ví mặc định
    final defaultWallets = [
      WalletModel(
        id: '1',
        name: 'Tiền mặt',
        balance: 2000000,
        type: 'Tiền mặt',
        colorValue: 0xFF4CAF50, // Xanh lá
      ),
      WalletModel(
        id: '2',
        name: 'Tài khoản MB Bank',
        balance: 15000000,
        type: 'Ngân hàng',
        colorValue: 0xFF2196F3, // Xanh dương
      ),
      WalletModel(
        id: '3',
        name: 'Ví MoMo',
        balance: 850000,
        type: 'Ví điện tử',
        colorValue: 0xFFE91E63, // Hồng MoMo
      ),
    ];
    walletsNotifier.value = defaultWallets;
    await _saveToPrefs();
  }

  Future<void> saveWallet(WalletModel wallet) async {
    final list = List<WalletModel>.from(walletsNotifier.value);
    final index = list.indexWhere((w) => w.id == wallet.id);
    if (index != -1) {
      list[index] = wallet;
    } else {
      list.add(wallet);
    }
    walletsNotifier.value = list;
    await _saveToPrefs();
  }

  Future<void> deleteWallet(String id) async {
    final list = List<WalletModel>.from(walletsNotifier.value);
    list.removeWhere((w) => w.id == id);
    walletsNotifier.value = list;
    await _saveToPrefs();
  }

  /// Chuyển tiền từ ví này sang ví khác
  Future<bool> transferMoney({
    required String fromWalletId,
    required String toWalletId,
    required double amount,
  }) async {
    if (amount <= 0 || fromWalletId == toWalletId) return false;

    final list = List<WalletModel>.from(walletsNotifier.value);
    final fromIdx = list.indexWhere((w) => w.id == fromWalletId);
    final toIdx = list.indexWhere((w) => w.id == toWalletId);

    if (fromIdx == -1 || toIdx == -1) return false;
    if (list[fromIdx].balance < amount) return false; // Không đủ tiền

    list[fromIdx] = list[fromIdx].copyWith(
      balance: list[fromIdx].balance - amount,
    );
    list[toIdx] = list[toIdx].copyWith(
      balance: list[toIdx].balance + amount,
    );

    walletsNotifier.value = list;
    await _saveToPrefs();
    return true;
  }

  /// Cộng hoặc trừ trực tiếp số dư ví khi phát sinh/sửa/xóa giao dịch thu chi
  Future<void> adjustBalance({
    required String walletId,
    required double delta,
  }) async {
    if (delta == 0) return;
    if (walletsNotifier.value.isEmpty) {
      await loadWallets();
    }
    final list = List<WalletModel>.from(walletsNotifier.value);
    final idx = list.indexWhere((w) => w.id == walletId);
    if (idx == -1) return;

    list[idx] = list[idx].copyWith(balance: list[idx].balance + delta);
    walletsNotifier.value = list;
    await _saveToPrefs();
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final maps = walletsNotifier.value.map((e) => e.toMap()).toList();
      await prefs.setString(_storageKey, jsonEncode(maps));
      await CloudSyncService().saveUserDoc('wallets', {'items': maps});
    } catch (e) {
      debugPrint('Error saving wallets: $e');
    }
  }
}
