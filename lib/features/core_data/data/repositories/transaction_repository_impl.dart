import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/transaction.dart' as domain;
import '../../domain/repositories/transaction_repository.dart';
import '../local/app_database.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  TransactionRepositoryImpl(this._db);

  domain.Transaction _fromDbData(Transaction data) {
    return domain.Transaction(
      id: data.id,
      amount: data.amount,
      type: domain.TransactionType.values.byName(data.type),
      categoryId: data.categoryId,
      accountId: data.accountId,
      toAccountId: data.toAccountId,
      merchant: data.merchant,
      note: data.note,
      tags: (jsonDecode(data.tags) as List).cast<String>(),
      images: (jsonDecode(data.images) as List).cast<String>(),
      location: data.location != null
          ? domain.Location.fromJson(jsonDecode(data.location!))
          : null,
      source: domain.TransactionSource.values.byName(data.source),
      status: domain.TransactionStatus.values.byName(data.status),
      auditNote: data.auditNote,
      notificationId: data.notificationId,
      createdAt: data.createdAt,
      updatedAt: data.updatedAt,
      userId: data.userId,
    );
  }

  TransactionsCompanion _toDbCompanion(domain.Transaction t) {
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
  Future<domain.Transaction> create(domain.Transaction transaction) async {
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
  Future<domain.Transaction> update(domain.Transaction transaction) async {
    final tx = transaction.copyWith(updatedAt: DateTime.now());
    await _db.updateTransaction(_toDbCompanion(tx));
    return tx;
  }

  @override
  Future<void> delete(String id) async {
    await _db.deleteTransaction(id);
  }

  @override
  Future<domain.Transaction?> getById(String id) async {
    final data = await _db.getTransactionById(id);
    return data != null ? _fromDbData(data) : null;
  }

  @override
  Future<List<domain.Transaction>> getAll({
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    String? accountId,
    domain.TransactionType? type,
    domain.TransactionStatus? status,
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
      domain.TransactionType type, DateTime start, DateTime end) async {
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
      status: domain.TransactionStatus.confirmed,
    );
    double total = 0;
    for (final tx in transactions) {
      if (tx.type == domain.TransactionType.income) {
        total += tx.amount;
      } else if (tx.type == domain.TransactionType.expense) {
        total -= tx.amount;
      }
    }
    return total;
  }

  @override
  Future<List<domain.Transaction>> getPendingAudit() async {
    final results = await _db.getAllTransactions(
      status: domain.TransactionStatus.pending.name,
    );
    return results.map(_fromDbData).toList();
  }

  @override
  Future<List<domain.Transaction>> getUnsynced() async {
    return [];
  }

  @override
  Future<void> markSynced(List<String> ids) async {}

  @override
  Future<void> markConflict(String id, domain.Transaction cloudVersion) async {}
}
