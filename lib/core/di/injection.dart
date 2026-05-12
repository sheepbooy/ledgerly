import 'package:get_it/get_it.dart';
import 'package:uuid/uuid.dart';

import '../../features/core_data/data/local/app_database.dart';
import '../../features/core_data/data/repositories/transaction_repository_impl.dart';
import '../../features/core_data/data/repositories/account_repository_impl.dart';
import '../../features/core_data/data/repositories/category_repository_impl.dart';
import '../../features/core_data/data/repositories/budget_repository_impl.dart';
import '../../features/core_data/domain/repositories/transaction_repository.dart';
import '../../features/core_data/domain/repositories/account_repository.dart';
import '../../features/core_data/domain/repositories/category_repository.dart';
import '../../features/core_data/domain/repositories/budget_repository.dart';
import '../../features/core_data/domain/models/category.dart' as domain;
import '../../features/core_data/domain/models/account.dart' as domain;
import '../../features/core_data/domain/models/transaction.dart' as domain;

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  // 数据库
  final database = AppDatabase();
  getIt.registerSingleton<AppDatabase>(database);

  // Repository
  getIt.registerLazySingleton<TransactionRepository>(
    () => TransactionRepositoryImpl(database),
  );
  getIt.registerLazySingleton<AccountRepository>(
    () => AccountRepositoryImpl(database),
  );
  getIt.registerLazySingleton<CategoryRepository>(
    () => CategoryRepositoryImpl(database),
  );
  getIt.registerLazySingleton<BudgetRepository>(
    () => BudgetRepositoryImpl(database),
  );

  // 初始化默认数据
  await _seedDefaultData();
}

Future<void> _seedDefaultData() async {
  final catRepo = getIt<CategoryRepository>();
  final accRepo = getIt<AccountRepository>();
  const uuid = Uuid();

  // 检查是否已有数据
  final existingCats = await catRepo.getAll();
  if (existingCats.isNotEmpty) return;

  // 默认支出分类
  final expenseCategories = [
    {'name': '餐饮', 'icon': '🍜', 'color': '#FF5722'},
    {'name': '交通', 'icon': '🚗', 'color': '#2196F3'},
    {'name': '购物', 'icon': '🛒', 'color': '#E91E63'},
    {'name': '居家', 'icon': '🏠', 'color': '#795548'},
    {'name': '娱乐', 'icon': '🎮', 'color': '#9C27B0'},
    {'name': '医疗', 'icon': '💊', 'color': '#F44336'},
    {'name': '教育', 'icon': '📚', 'color': '#3F51B5'},
    {'name': '通讯', 'icon': '📱', 'color': '#00BCD4'},
    {'name': '服饰', 'icon': '👔', 'color': '#FF9800'},
    {'name': '美容', 'icon': '💄', 'color': '#E040FB'},
    {'name': '运动', 'icon': '⚽', 'color': '#4CAF50'},
    {'name': '社交', 'icon': '🍻', 'color': '#FFC107'},
  ];

  // 默认收入分类
  final incomeCategories = [
    {'name': '工资', 'icon': '💰', 'color': '#4CAF50'},
    {'name': '奖金', 'icon': '🎁', 'color': '#FF9800'},
    {'name': '投资', 'icon': '📈', 'color': '#2196F3'},
    {'name': '兼职', 'icon': '💼', 'color': '#9C27B0'},
    {'name': '红包', 'icon': '🧧', 'color': '#F44336'},
    {'name': '退款', 'icon': '↩️', 'color': '#00BCD4'},
  ];

  for (final cat in expenseCategories) {
    await catRepo.create(domain.Category(
      id: uuid.v4(),
      name: cat['name']!,
      icon: cat['icon']!,
      color: cat['color']!,
      type: domain.TransactionType.expense,
      isDefault: true,
    ));
  }

  for (final cat in incomeCategories) {
    await catRepo.create(domain.Category(
      id: uuid.v4(),
      name: cat['name']!,
      icon: cat['icon']!,
      color: cat['color']!,
      type: domain.TransactionType.income,
      isDefault: true,
    ));
  }

  // 默认账户
  final existingAccs = await accRepo.getAll(includeArchived: true);
  if (existingAccs.isEmpty) {
    final now = DateTime.now();
    final defaultAccounts = [
      {'name': '现金', 'type': domain.AccountType.cash, 'icon': '💵'},
      {'name': '支付宝', 'type': domain.AccountType.alipay, 'icon': '💳'},
      {'name': '微信', 'type': domain.AccountType.wechat, 'icon': '💬'},
      {'name': '银行卡', 'type': domain.AccountType.bank, 'icon': '🏦'},
    ];

    for (int i = 0; i < defaultAccounts.length; i++) {
      final acc = defaultAccounts[i];
      await accRepo.create(domain.Account(
        id: uuid.v4(),
        name: acc['name'] as String,
        type: acc['type'] as domain.AccountType,
        icon: acc['icon'] as String,
        balance: 0,
        isDefault: i == 0,
        userId: 'local-user',
        createdAt: now,
        updatedAt: now,
      ));
    }
  }
}
