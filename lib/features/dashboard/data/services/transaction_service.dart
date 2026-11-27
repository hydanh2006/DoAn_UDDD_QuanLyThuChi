import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:doan_appqlthuchi/core/services/user_session_service.dart';
import '../models/transaction_model.dart';
import 'budget_service.dart';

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

  // Thêm giao dịch mới vào Firestore và tự động kiểm tra cảnh báo ngân sách
  Future<void> addTransaction(TransactionModel transaction) async {
    await _collection.add(transaction.toMap());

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

  // Cập nhật giao dịch trên Firestore
  Future<void> updateTransaction(TransactionModel transaction) async {
    await _collection.doc(transaction.id).update(transaction.toMap());
  }

  // Xóa giao dịch khỏi Firestore
  Future<void> deleteTransaction(String id) async {
    await _collection.doc(id).delete();
  }
}
