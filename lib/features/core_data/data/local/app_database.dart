import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Transactions,
  Accounts,
  Categories,
  Budgets,
  NlpPreferences,
  SyncQueue,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(DatabaseConnection super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // 未来版本迁移逻辑
    },
  );

  // ========== Transaction CRUD ==========

  Future<List<Transaction>> getAllTransactions({
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    String? accountId,
    String? type,
    String? status,
    int? limit,
    int? offset,
  }) async {
    var query = select(transactions);

    if (startDate != null) {
      query = query..where((t) => t.createdAt.isBiggerOrEqualValue(startDate));
    }
    if (endDate != null) {
      query = query..where((t) => t.createdAt.isSmallerOrEqualValue(endDate));
    }
    if (categoryId != null) {
      query = query..where((t) => t.categoryId.equals(categoryId));
    }
    if (accountId != null) {
      query = query..where((t) => t.accountId.equals(accountId));
    }
    if (type != null) {
      query = query..where((t) => t.type.equals(type));
    }
    if (status != null) {
      query = query..where((t) => t.status.equals(status));
    }

    query = query..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);

    if (limit != null) {
      query = query..limit(limit, offset: offset);
    }

    return query.get();
  }

  Future<Transaction?> getTransactionById(String id) async {
    return (select(transactions)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> insertTransaction(TransactionsCompanion entry) async {
    return into(transactions).insert(entry);
  }

  Future<bool> updateTransaction(TransactionsCompanion entry) async {
    return update(transactions).replace(entry);
  }

  Future<int> deleteTransaction(String id) async {
    return (delete(transactions)..where((t) => t.id.equals(id))).go();
  }

  // ========== Account CRUD ==========

  Future<List<Account>> getAllAccounts({bool includeArchived = false}) async {
    var query = select(accounts);
    if (!includeArchived) {
      query = query..where((a) => a.isArchived.equals(false));
    }
    return query.get();
  }

  Future<Account?> getAccountById(String id) async {
    return (select(accounts)..where((a) => a.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> insertAccount(AccountsCompanion entry) async {
    return into(accounts).insert(entry);
  }

  Future<bool> updateAccount(AccountsCompanion entry) async {
    return update(accounts).replace(entry);
  }

  Future<int> deleteAccount(String id) async {
    return (delete(accounts)..where((a) => a.id.equals(id))).go();
  }

  Future<void> updateAccountBalance(String id, double delta) async {
    final account = await getAccountById(id);
    if (account != null) {
      final newBalance = account.balance + delta;
      await (update(accounts)..where((a) => a.id.equals(id))).write(
        AccountsCompanion(balance: Value(newBalance)),
      );
    }
  }

  // ========== Category CRUD ==========

  Future<List<Category>> getAllCategories({String? type, String? parentId}) async {
    var query = select(categories);
    if (type != null) {
      query = query..where((c) => c.type.equals(type));
    }
    if (parentId != null) {
      query = query..where((c) => c.parentId.equals(parentId));
    }
    query = query..orderBy([(c) => OrderingTerm.asc(c.sortOrder)]);
    return query.get();
  }

  Future<Category?> getCategoryById(String id) async {
    return (select(categories)..where((c) => c.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> insertCategory(CategoriesCompanion entry) async {
    return into(categories).insert(entry);
  }

  Future<bool> updateCategory(CategoriesCompanion entry) async {
    return update(categories).replace(entry);
  }

  Future<int> deleteCategory(String id) async {
    return (delete(categories)..where((c) => c.id.equals(id))).go();
  }

  // ========== Budget CRUD ==========

  Future<List<Budget>> getBudgetsByMonth(String month) async {
    return (select(budgets)..where((b) => b.month.equals(month))).get();
  }

  Future<Budget?> getBudgetByMonthAndCategory(
      String month, String? categoryId) async {
    var query = select(budgets)
      ..where((b) => b.month.equals(month));
    if (categoryId != null) {
      query = query..where((b) => b.categoryId.equals(categoryId));
    } else {
      query = query..where((b) => b.categoryId.isNull());
    }
    return query.getSingleOrNull();
  }

  Future<int> insertBudget(BudgetsCompanion entry) async {
    return into(budgets).insert(entry);
  }

  Future<bool> updateBudget(BudgetsCompanion entry) async {
    return update(budgets).replace(entry);
  }

  Future<int> deleteBudget(String id) async {
    return (delete(budgets)..where((b) => b.id.equals(id))).go();
  }

  // ========== NLP Preference CRUD ==========

  Future<NlpPreference?> getNlpPreferenceByKeyword(
      String keyword, String userId) async {
    return (select(nlpPreferences)
          ..where((n) => n.keyword.equals(keyword) & n.userId.equals(userId)))
        .getSingleOrNull();
  }

  Future<List<NlpPreference>> getTopNlpPreferences(
      String keyword, String userId, {int limit = 3}) async {
    return (select(nlpPreferences)
          ..where((n) =>
              n.keyword.like('%$keyword%') & n.userId.equals(userId))
          ..orderBy([(n) => OrderingTerm.desc(n.hitCount)])
          ..limit(limit))
        .get();
  }

  Future<int> insertNlpPreference(NlpPreferencesCompanion entry) async {
    return into(nlpPreferences).insert(entry);
  }

  Future<void> incrementNlpHitCount(String id) async {
    await customUpdate(
      'UPDATE nlp_preferences SET hit_count = hit_count + 1 WHERE id = ?',
      variables: [Variable.withString(id)],
    );
  }

  // ========== Sync Queue ==========

  Future<List<SyncQueueData>> getPendingSyncItems() async {
    return (select(syncQueue)
          ..where((s) => s.status.equals('pending'))
          ..orderBy([(s) => OrderingTerm.asc(s.createdAt)]))
        .get();
  }

  Future<int> insertSyncItem(SyncQueueCompanion entry) async {
    return into(syncQueue).insert(entry);
  }

  Future<void> markSyncItemCompleted(String id) async {
    await (update(syncQueue)..where((s) => s.id.equals(id))).write(
      const SyncQueueCompanion(status: Value('completed')),
    );
  }

  Future<void> markSyncItemFailed(String id) async {
    await customUpdate(
      'UPDATE sync_queue SET retry_count = retry_count + 1, status = CASE WHEN retry_count >= 3 THEN \'failed\' ELSE \'pending\' END WHERE id = ?',
      variables: [Variable.withString(id)],
    );
  }

  // ========== Statistics ==========

  Future<double> getTotalByType(
      String type, DateTime start, DateTime end) async {
    final result = await customSelect(
      'SELECT COALESCE(SUM(amount), 0) as total FROM transactions WHERE type = ? AND status = \'confirmed\' AND created_at BETWEEN ? AND ?',
      variables: [
        Variable.withString(type),
        Variable.withDateTime(start),
        Variable.withDateTime(end),
      ],
    ).getSingle();
    return result.read<double>('total');
  }

  Future<Map<String, double>> getTotalByCategory(
      DateTime start, DateTime end) async {
    final results = await customSelect(
      'SELECT category_id, COALESCE(SUM(amount), 0) as total FROM transactions WHERE status = \'confirmed\' AND created_at BETWEEN ? AND ? GROUP BY category_id',
      variables: [
        Variable.withDateTime(start),
        Variable.withDateTime(end),
      ],
    ).get();

    return {for (var r in results) r.read<String>('category_id'): r.read<double>('total')};
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'ledgerly.db'));
    return NativeDatabase.createInBackground(file);
  });
}
