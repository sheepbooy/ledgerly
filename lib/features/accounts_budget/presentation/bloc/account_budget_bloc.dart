import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../core_data/domain/models/account.dart';
import '../../../core_data/domain/models/budget.dart';
import '../../domain/managers/account_manager.dart';
import '../../domain/managers/budget_manager.dart';

// Events
abstract class AccountBudgetEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class AccountsLoad extends AccountBudgetEvent {}

class AccountAdd extends AccountBudgetEvent {
  final String name;
  final AccountType type;
  final String userId;
  final double initialBalance;

  AccountAdd({
    required this.name,
    required this.type,
    required this.userId,
    this.initialBalance = 0,
  });

  @override
  List<Object?> get props => [name, type, userId, initialBalance];
}

class AccountUpdate extends AccountBudgetEvent {
  final Account account;

  AccountUpdate({required this.account});

  @override
  List<Object?> get props => [account.id];
}

class AccountDelete extends AccountBudgetEvent {
  final String id;

  AccountDelete({required this.id});

  @override
  List<Object?> get props => [id];
}

class AccountArchive extends AccountBudgetEvent {
  final String id;

  AccountArchive({required this.id});

  @override
  List<Object?> get props => [id];
}

class AccountTransfer extends AccountBudgetEvent {
  final String fromId;
  final String toId;
  final double amount;

  AccountTransfer({
    required this.fromId,
    required this.toId,
    required this.amount,
  });

  @override
  List<Object?> get props => [fromId, toId, amount];
}

class BudgetsLoad extends AccountBudgetEvent {
  final String month;

  BudgetsLoad({required this.month});

  @override
  List<Object?> get props => [month];
}

class BudgetSetMonthly extends AccountBudgetEvent {
  final String month;
  final double amount;
  final String userId;

  BudgetSetMonthly({
    required this.month,
    required this.amount,
    required this.userId,
  });

  @override
  List<Object?> get props => [month, amount, userId];
}

class BudgetSetCategory extends AccountBudgetEvent {
  final String month;
  final String categoryId;
  final double amount;
  final String userId;

  BudgetSetCategory({
    required this.month,
    required this.categoryId,
    required this.amount,
    required this.userId,
  });

  @override
  List<Object?> get props => [month, categoryId, amount, userId];
}

class BudgetStatusLoad extends AccountBudgetEvent {
  final String month;

  BudgetStatusLoad({required this.month});

  @override
  List<Object?> get props => [month];
}

class BudgetDelete extends AccountBudgetEvent {
  final String id;

  BudgetDelete({required this.id});

  @override
  List<Object?> get props => [id];
}

// States
abstract class AccountBudgetState extends Equatable {
  @override
  List<Object?> get props => [];
}

class AccountBudgetInitial extends AccountBudgetState {}

class AccountBudgetLoading extends AccountBudgetState {}

class AccountsLoaded extends AccountBudgetState {
  final List<Account> accounts;

  AccountsLoaded({required this.accounts});

  @override
  List<Object?> get props => accounts.map((a) => a.id).toList();
}

class BudgetsLoaded extends AccountBudgetState {
  final List<Budget> budgets;
  final String month;

  BudgetsLoaded({required this.budgets, required this.month});

  @override
  List<Object?> get props => [month, ...budgets.map((b) => b.id)];
}

class BudgetStatusLoaded extends AccountBudgetState {
  final List<BudgetStatus> statuses;

  BudgetStatusLoaded({required this.statuses});

  @override
  List<Object?> get props => statuses.map((s) => s.categoryId).toList();
}

class AccountBudgetSuccess extends AccountBudgetState {
  final String message;

  AccountBudgetSuccess({required this.message});

  @override
  List<Object?> get props => [message];
}

class AccountBudgetError extends AccountBudgetState {
  final String message;

  AccountBudgetError({required this.message});

  @override
  List<Object?> get props => [message];
}

// BLoC
class AccountBudgetBloc extends Bloc<AccountBudgetEvent, AccountBudgetState> {
  final AccountManager _accountManager;
  final BudgetManager _budgetManager;

  AccountBudgetBloc(this._accountManager, this._budgetManager)
      : super(AccountBudgetInitial()) {
    on<AccountsLoad>(_onLoadAccounts);
    on<AccountAdd>(_onAddAccount);
    on<AccountUpdate>(_onUpdateAccount);
    on<AccountDelete>(_onDeleteAccount);
    on<AccountArchive>(_onArchiveAccount);
    on<AccountTransfer>(_onTransfer);
    on<BudgetsLoad>(_onLoadBudgets);
    on<BudgetSetMonthly>(_onSetMonthlyBudget);
    on<BudgetSetCategory>(_onSetCategoryBudget);
    on<BudgetStatusLoad>(_onLoadBudgetStatus);
    on<BudgetDelete>(_onDeleteBudget);
  }

  Future<void> _onLoadAccounts(
    AccountsLoad event,
    Emitter<AccountBudgetState> emit,
  ) async {
    emit(AccountBudgetLoading());
    try {
      final accounts = await _accountManager.getAccounts(includeArchived: true);
      emit(AccountsLoaded(accounts: accounts));
    } catch (e) {
      emit(AccountBudgetError(message: e.toString()));
    }
  }

  Future<void> _onAddAccount(
    AccountAdd event,
    Emitter<AccountBudgetState> emit,
  ) async {
    try {
      await _accountManager.addAccount(
        name: event.name,
        type: event.type,
        userId: event.userId,
        initialBalance: event.initialBalance,
      );
      emit(AccountBudgetSuccess(message: '账户添加成功'));
      add(AccountsLoad());
    } catch (e) {
      emit(AccountBudgetError(message: e.toString()));
    }
  }

  Future<void> _onUpdateAccount(
    AccountUpdate event,
    Emitter<AccountBudgetState> emit,
  ) async {
    try {
      await _accountManager.updateAccount(event.account);
      emit(AccountBudgetSuccess(message: '账户更新成功'));
      add(AccountsLoad());
    } catch (e) {
      emit(AccountBudgetError(message: e.toString()));
    }
  }

  Future<void> _onDeleteAccount(
    AccountDelete event,
    Emitter<AccountBudgetState> emit,
  ) async {
    try {
      await _accountManager.deleteAccount(event.id);
      emit(AccountBudgetSuccess(message: '账户删除成功'));
      add(AccountsLoad());
    } catch (e) {
      emit(AccountBudgetError(message: e.toString()));
    }
  }

  Future<void> _onArchiveAccount(
    AccountArchive event,
    Emitter<AccountBudgetState> emit,
  ) async {
    try {
      await _accountManager.archiveAccount(event.id);
      emit(AccountBudgetSuccess(message: '账户已归档'));
      add(AccountsLoad());
    } catch (e) {
      emit(AccountBudgetError(message: e.toString()));
    }
  }

  Future<void> _onTransfer(
    AccountTransfer event,
    Emitter<AccountBudgetState> emit,
  ) async {
    try {
      await _accountManager.transfer(
        fromAccountId: event.fromId,
        toAccountId: event.toId,
        amount: event.amount,
      );
      emit(AccountBudgetSuccess(message: '转账成功'));
      add(AccountsLoad());
    } catch (e) {
      emit(AccountBudgetError(message: e.toString()));
    }
  }

  Future<void> _onLoadBudgets(
    BudgetsLoad event,
    Emitter<AccountBudgetState> emit,
  ) async {
    emit(AccountBudgetLoading());
    try {
      final budgets = await _budgetManager.getBudgetsByMonth(event.month);
      emit(BudgetsLoaded(budgets: budgets, month: event.month));
    } catch (e) {
      emit(AccountBudgetError(message: e.toString()));
    }
  }

  Future<void> _onSetMonthlyBudget(
    BudgetSetMonthly event,
    Emitter<AccountBudgetState> emit,
  ) async {
    try {
      await _budgetManager.setMonthlyBudget(
        month: event.month,
        amount: event.amount,
        userId: event.userId,
      );
      emit(AccountBudgetSuccess(message: '月度预算设置成功'));
      add(BudgetsLoad(month: event.month));
    } catch (e) {
      emit(AccountBudgetError(message: e.toString()));
    }
  }

  Future<void> _onSetCategoryBudget(
    BudgetSetCategory event,
    Emitter<AccountBudgetState> emit,
  ) async {
    try {
      await _budgetManager.setCategoryBudget(
        month: event.month,
        categoryId: event.categoryId,
        amount: event.amount,
        userId: event.userId,
      );
      emit(AccountBudgetSuccess(message: '分类预算设置成功'));
      add(BudgetsLoad(month: event.month));
    } catch (e) {
      emit(AccountBudgetError(message: e.toString()));
    }
  }

  Future<void> _onLoadBudgetStatus(
    BudgetStatusLoad event,
    Emitter<AccountBudgetState> emit,
  ) async {
    emit(AccountBudgetLoading());
    try {
      final statuses = await _budgetManager.getBudgetStatus(event.month);
      emit(BudgetStatusLoaded(statuses: statuses));
    } catch (e) {
      emit(AccountBudgetError(message: e.toString()));
    }
  }

  Future<void> _onDeleteBudget(
    BudgetDelete event,
    Emitter<AccountBudgetState> emit,
  ) async {
    try {
      await _budgetManager.deleteBudget(event.id);
      emit(AccountBudgetSuccess(message: '预算删除成功'));
    } catch (e) {
      emit(AccountBudgetError(message: e.toString()));
    }
  }
}
