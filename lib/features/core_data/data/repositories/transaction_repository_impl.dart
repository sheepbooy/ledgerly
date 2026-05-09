import 'dart:convert';
import 'package:uuid/uuid.dart';

import '../../domain/models/transaction.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../local/app_database.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  TransactionRepositoryImpl(this._db);

  Transaction _fromDbData(dynamic data) {
    return Transaction(
      id: data.id as String,
      amount: data.amount as double,
      type: TransactionType.values.byName(data.type as String),
      categoryId: data.categoryId as String,
      accountId: data.accountId as String,
      toAccountId: data.toAccountId as String?,
      merchant: data.merchant as String?,
      note: data.note as String?,
      tags: (jsonDecode(data.tags as String) as List).cast<String>(),
      images: (jsonDecode(data.images as String) as List).cast<String>(),
      location: data.location != null
          ? Location.fromJson(jsonDecode(data.location as String))
          : null,
      source: TransactionSource.values.byName(data.source as String),
      status: TransactionStatus.values.byName(data.status as String),
      auditNote: data.auditNote as String?,
      notificationId: data.notificationId as String?,
      createdAt: data.createdAt as DateTime,
      updatedAt: data.updatedAt as DateTime,
      userId: data.userId as String,
    );
  }

  TransactionsCompanion _toDbCompanion(Transaction t) {
    return TransactionsCompanion.insert(
      id: t.id,
      amount: t.amount,
      type: t.type.name,
      categoryId: t.categoryId,
      accountId: t.accountId,
      toAccountId: Value(t.toAccountId),
      merchant: Value(t.merchant),
      note: Value(t.note),
      tags: Value(jsonEncode(t.tags)),
      images: Value(jsonEncode(t.images)),
      location: Value(t.location != null ? jsonEncode(t.location!.toJson()) : null),
      source: t.source.name,
      status: Value(t.status.name),
      auditNote: Value(t.auditNote),
      notificationId: Value(t.notificationId),
      createdAt: t.createdAt,
      updatedAt: t.updatedAt,
      userId: t.userId,
    );
  }

  @override
  Future<Transaction> create(Transaction transaction) async {
    final id = transaction.id.isEmpty ? _uuid.v4() : transaction.id;
    final tx = transaction.copyWith(
      id: id,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    await _db.insertTransaction(_toDbCompanion(tx));
    return tx;
  }

  @override
  Future<Transaction> update(Transaction transaction) async {
    final tx = transaction.copyWith(updatedAt: DateTime.now());
    await _db.updateTransaction(_toDbCompanion(tx));
    return tx;
  }

  @override
  Future<void> delete(String id) async {
    await _db.deleteTransaction(id);
  }

  @override
  Future<Transaction?> getById(String id) async {
    final data = await _db.getTransactionById(id);
    return data != null ? _fromDbData(data) : null;
  }

  @override
  Future<List<Transaction>> getAll({
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    String? accountId,
    TransactionType? type,
    TransactionStatus? status,
    int? limit,
    int? offset,
  }) async {
    final results = await _db.getAllTransactions(
      startDate: startDate,
      endDate: endDate,
      categoryId: categoryId,
      accountId: accountId,
      type: type?.name,
      status: status?.name,
      limit: limit,
      offset: offset,
    );
    return results.map(_fromDbData).toList();
  }

  @override
  Future<double> getTotalByType(
      TransactionType type, DateTime start, DateTime end) async {
    return _db.getTotalByType(type.name, start, end);
  }

  @override
  Future<Map<String, double>> getTotalByCategory(
      DateTime start, DateTime end) async {
    return _db.getTotalByCategory(start, end);
  }

  @override
  Future<double> getTotalByAccount(
      String accountId, DateTime start, DateTime end) async {
    final transactions = await getAll(
      startDate: start,
      endDate: end,
      accountId: accountId,
      status: TransactionStatus.confirmed,
    );
    double total = 0;
    for (final tx in transactions) {
      if (tx.type == TransactionType.income) {
        total += tx.amount;
      } else if (tx.type == TransactionType.expense) {
        total -= tx.amount;
      }
    }
    return total;
  }

  @override
  Future<List<Transaction>> getPendingAudit() async {
    final results = await _db.getAllTransactions(
      status: TransactionStatus.pending.name,
    );
    return results.map(_fromDbData).toList();
  }

  @override
  Future<List<Transaction>> getUnsynced() async {
    // TODO: 实现同步队列查询
    return [];
  }

  @override
  Future<void> markSynced(List<String> ids) async {
    // TODO: 实现同步标记
  }

  @override
  Future<void> markConflict(String id, Transaction cloudVersion) async {
    // TODO: 实现冲突标记
  }
}
