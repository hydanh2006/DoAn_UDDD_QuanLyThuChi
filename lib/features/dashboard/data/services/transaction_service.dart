import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:doan_appqlthuchi/core/services/user_session_service.dart';
import '../models/transaction_model.dart';
import 'budget_service.dart';
import 'wallet_service.dart';

class TransactionService {
  // Mỗi tài khoản lưu trữ giao dịch ở một subcollection riêng biệt trên Firestore
  CollectionReference get _collection {
    final username = UserSessionService().currentUsername;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(username)
        .collection('transactions');
  }

  // Lắng nghe danh sách giao dịch Realtime từ Firestore
  Stream<List<TransactionModel>> getTransactionsStream() {
    return _collection
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return TransactionModel.fromMap(
          doc.id,
          doc.data() as Map<String, dynamic>,
        );
      }).toList();
    });
  }

  // Thêm giao dịch mới vào Firestore, cập nhật số dư ví và kiểm tra ngân sách
  Future<void> addTransaction(TransactionModel transaction) async {
    await _collection.add(transaction.toMap());

    // Tự động cộng/trừ số dư ví tương ứng
    if (transaction.walletId != null && transaction.walletId!.isNotEmpty) {
      final delta =
          transaction.isIncome ? transaction.amount : -transaction.amount;
      await WalletService().adjustBalance(
        walletId: transaction.walletId!,
        delta: delta,
      );
    }

    // Nếu là khoản chi tiêu, tự động kiểm tra vượt hạn mức ngân sách
    if (!transaction.isIncome) {
      try {
        final snapshot = await _collection.get();
        final allTransactions = snapshot.docs.map((doc) {
          return TransactionModel.fromMap(
            doc.id,
            doc.data() as Map<String, dynamic>,
          );
        }).toList();

        await BudgetService().checkBudgetAlertOnNewTransaction(
          transaction,
          allTransactions,
        );
      } catch (e) {
        await BudgetService().checkBudgetAlertOnNewTransaction(
          transaction,
          [],
        );
      }
    }
  }

  // Cập nhật giao dịch trên Firestore và đồng bộ lại số dư ví
  Future<void> updateTransaction(TransactionModel transaction) async {
    final docRef = _collection.doc(transaction.id);
    final oldSnap = await docRef.get();
    if (oldSnap.exists) {
      final oldTx = TransactionModel.fromMap(
        oldSnap.id,
        oldSnap.data() as Map<String, dynamic>,
      );
      if (oldTx.walletId != null && oldTx.walletId!.isNotEmpty) {
        final revertDelta = oldTx.isIncome ? -oldTx.amount : oldTx.amount;
        await WalletService().adjustBalance(
          walletId: oldTx.walletId!,
          delta: revertDelta,
        );
      }
    }

    await docRef.update(transaction.toMap());

    if (transaction.walletId != null && transaction.walletId!.isNotEmpty) {
      final applyDelta =
          transaction.isIncome ? transaction.amount : -transaction.amount;
      await WalletService().adjustBalance(
        walletId: transaction.walletId!,
        delta: applyDelta,
      );
    }
  }

  // Xóa giao dịch khỏi Firestore và hoàn tác số dư ví
  Future<void> deleteTransaction(String id) async {
    final docRef = _collection.doc(id);
    final snap = await docRef.get();
    if (snap.exists) {
      final tx = TransactionModel.fromMap(
        snap.id,
        snap.data() as Map<String, dynamic>,
      );
      if (tx.walletId != null && tx.walletId!.isNotEmpty) {
        final revertDelta = tx.isIncome ? -tx.amount : tx.amount;
        await WalletService().adjustBalance(
          walletId: tx.walletId!,
          delta: revertDelta,
        );
      }
    }
    await docRef.delete();
  }
}
