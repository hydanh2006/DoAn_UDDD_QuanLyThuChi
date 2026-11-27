import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:doan_appqlthuchi/core/services/user_session_service.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/models/transaction_model.dart';

/// Dịch vụ đồng bộ dữ liệu người dùng & tài khoản lên Cloud Firestore
class CloudSyncService {
  static final CloudSyncService _instance = CloudSyncService._internal();
  factory CloudSyncService() => _instance;
  CloudSyncService._internal();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Future<void> saveAccountCredentials(String username, String password) async {
    try {
      await _db.collection('users').doc(username).set({
        'username': username,
        'password': password,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('CloudSync saveAccountCredentials error: $e');
    }
  }

  Future<String?> fetchAccountPassword(String username) async {
    try {
      final doc = await _db.collection('users').doc(username).get();
      if (doc.exists && doc.data() != null) {
        return doc.data()!['password']?.toString();
      }
    } catch (e) {
      debugPrint('CloudSync fetchAccountPassword error: $e');
    }
    return null;
  }

  Future<void> saveUserDoc(String docName, Map<String, dynamic> data) async {
    try {
      final username = UserSessionService().currentUsername;
      await _db
          .collection('users')
          .doc(username)
          .collection('app_data')
          .doc(docName)
          .set({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('CloudSync saveUserDoc($docName) error: $e');
    }
  }

  Future<Map<String, dynamic>?> loadUserDoc(String docName) async {
    try {
      final username = UserSessionService().currentUsername;
      final doc = await _db
          .collection('users')
          .doc(username)
          .collection('app_data')
          .doc(docName)
          .get();
      if (doc.exists) {
        return doc.data();
      }
    } catch (e) {
      debugPrint('CloudSync loadUserDoc($docName) error: $e');
    }
    return null;
  }

  /// Lấy danh sách toàn bộ tài khoản & thống kê giao dịch (Dành riêng cho Admin)
  Future<List<Map<String, dynamic>>> fetchAllUsersSummary() async {
    final List<Map<String, dynamic>> result = [];
    try {
      final usersSnap = await _db.collection('users').get();
      for (final userDoc in usersSnap.docs) {
        final username = userDoc.id;
        final data = userDoc.data();
        final txSnap = await _db
            .collection('users')
            .doc(username)
            .collection('transactions')
            .get();

        double totalIncome = 0;
        double totalExpense = 0;
        for (final tx in txSnap.docs) {
          final txData = tx.data();
          final amount = (txData['amount'] as num?)?.toDouble() ?? 0.0;
          final isIncome = txData['isIncome'] == true;
          if (isIncome) {
            totalIncome += amount;
          } else {
            totalExpense += amount;
          }
        }

        result.add({
          'username': username,
          'password': data['password']?.toString() ?? '',
          'isLocked': data['isLocked'] == true,
          'txCount': txSnap.docs.length,
          'totalIncome': totalIncome,
          'totalExpense': totalExpense,
        });
      }
    } catch (e) {
      debugPrint('CloudSync fetchAllUsersSummary error: $e');
    }
    return result;
  }

  /// Admin khóa hoặc mở khóa tài khoản người dùng
  Future<void> adminToggleUserLock(String username, bool isLocked) async {
    if (username == 'admin') return;
    try {
      await _db.collection('users').doc(username).set({
        'isLocked': isLocked,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('CloudSync adminToggleUserLock error: $e');
    }
  }

  /// Kiểm tra tài khoản có đang bị Admin khóa hay không
  Future<bool> isUserLocked(String username) async {
    if (username == 'admin') return false;
    try {
      final doc = await _db.collection('users').doc(username).get();
      if (doc.exists && doc.data() != null) {
        return doc.data()!['isLocked'] == true;
      }
    } catch (e) {
      debugPrint('CloudSync isUserLocked error: $e');
    }
    return false;
  }

  /// Admin lấy danh sách giao dịch chi tiết của một tài khoản
  Future<List<TransactionModel>> fetchUserTransactions(String username) async {
    try {
      final snap = await _db
          .collection('users')
          .doc(username)
          .collection('transactions')
          .orderBy('date', descending: true)
          .get();
      return snap.docs
          .map((doc) => TransactionModel.fromMap(doc.id, doc.data()))
          .toList();
    } catch (e) {
      debugPrint('CloudSync fetchUserTransactions error: $e');
      return [];
    }
  }

  /// Admin đặt lại mật khẩu cho bất kỳ tài khoản nào
  Future<void> adminResetUserPassword(
      String username, String newPassword) async {
    await saveAccountCredentials(username, newPassword);
  }

  /// Admin xóa tài khoản và toàn bộ giao dịch trên Firestore của user đó
  Future<void> adminDeleteUser(String username) async {
    if (username == 'admin') return;
    try {
      final txSnap = await _db
          .collection('users')
          .doc(username)
          .collection('transactions')
          .get();
      for (final doc in txSnap.docs) {
        await doc.reference.delete();
      }
      final appDataSnap = await _db
          .collection('users')
          .doc(username)
          .collection('app_data')
          .get();
      for (final doc in appDataSnap.docs) {
        await doc.reference.delete();
      }
      await _db.collection('users').doc(username).delete();
    } catch (e) {
      debugPrint('CloudSync adminDeleteUser error: $e');
    }
  }

  /// Admin gửi thông báo chung toàn hệ thống
  Future<void> sendSystemBroadcast(String title, String content) async {
    try {
      await _db.collection('system').doc('broadcast').set({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'title': title,
        'content': content,
        'sender': 'admin',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('CloudSync sendSystemBroadcast error: $e');
    }
  }

  /// Lấy thông báo hệ thống mới nhất từ Admin
  Future<Map<String, dynamic>?> fetchLatestBroadcast() async {
    try {
      final doc = await _db.collection('system').doc('broadcast').get();
      if (doc.exists) return doc.data();
    } catch (e) {
      debugPrint('CloudSync fetchLatestBroadcast error: $e');
    }
    return null;
  }
}

/// Hỗ trợ nén/mã hóa ảnh Base64 nhẹ và hiển thị thống nhất (Base64 / URL / File)
class AppImageHelper {
  static const String _base64Prefix = 'data:image/jpeg;base64,';

  static bool isBase64(String? value) =>
      value != null && value.startsWith('data:image/');

  static bool isNetwork(String? value) =>
      value != null &&
      (value.startsWith('http://') || value.startsWith('https://'));

  static bool isValidImage(String? value) {
    if (value == null || value.isEmpty) return false;
    if (isBase64(value) || isNetwork(value)) return true;
    return File(value).existsSync();
  }

  static Uint8List? _decodeBase64(String value) {
    try {
      final idx = value.indexOf('base64,');
      final raw = idx != -1 ? value.substring(idx + 7) : value;
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  /// Chuyển file ảnh thành chuỗi Base64 nhẹ (nếu <= maxBytes) để đồng bộ qua Firestore
  static Future<String> fileToSyncedString(
    File file, {
    int maxBytes = 350000,
  }) async {
    try {
      final bytes = await file.readAsBytes();
      if (bytes.lengthInBytes <= maxBytes) {
        return '$_base64Prefix${base64Encode(bytes)}';
      }
    } catch (_) {}
    return file.path;
  }

  static ImageProvider? imageProvider(String? value) {
    if (!isValidImage(value)) return null;
    if (isBase64(value)) {
      final bytes = _decodeBase64(value!);
      if (bytes != null) return MemoryImage(bytes);
      return null;
    }
    if (isNetwork(value)) {
      return NetworkImage(value!);
    }
    return FileImage(File(value!));
  }

  static Widget buildImage(
    String? value, {
    BoxFit fit = BoxFit.cover,
    double? width,
    double? height,
  }) {
    if (!isValidImage(value)) {
      return const SizedBox.shrink();
    }
    if (isBase64(value)) {
      final bytes = _decodeBase64(value!);
      if (bytes != null) {
        return Image.memory(bytes, fit: fit, width: width, height: height);
      }
      return const SizedBox.shrink();
    }
    if (isNetwork(value)) {
      return Image.network(value!, fit: fit, width: width, height: height);
    }
    return Image.file(File(value!), fit: fit, width: width, height: height);
  }
}
