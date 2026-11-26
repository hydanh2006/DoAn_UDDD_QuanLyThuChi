import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction_model.dart';

class TransactionService {
  final CollectionReference _collection =
      FirebaseFirestore.instance.collection('transactions');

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

  // Thêm giao dịch mới vào Firestore
  Future<void> addTransaction(TransactionModel transaction) async {
    await _collection.add(transaction.toMap());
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
