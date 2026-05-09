import 'package:get_it/get_it.dart';

import '../../features/core_data/data/local/app_database.dart';
import '../../features/core_data/data/repositories/transaction_repository_impl.dart';
import '../../features/core_data/data/repositories/account_repository_impl.dart';
import '../../features/core_data/data/repositories/category_repository_impl.dart';
import '../../features/core_data/data/repositories/budget_repository_impl.dart';
import '../../features/core_data/domain/repositories/transaction_repository.dart';
import '../../features/core_data/domain/repositories/account_repository.dart';
import '../../features/core_data/domain/repositories/category_repository.dart';
import '../../features/core_data/domain/repositories/budget_repository.dart';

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
}
