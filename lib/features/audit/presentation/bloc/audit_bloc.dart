import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../core_data/domain/models/transaction.dart';
import '../../domain/engines/audit_engine.dart';
import '../../domain/services/audit_service.dart';

// Events
abstract class AuditEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class AuditLoadPending extends AuditEvent {}

class AuditLoadDuplicates extends AuditEvent {}

class AuditApproveRecord extends AuditEvent {
  final String id;
  final double? newAmount;
  final String? newCategoryId;

  AuditApproveRecord({required this.id, this.newAmount, this.newCategoryId});

  @override
  List<Object?> get props => [id, newAmount, newCategoryId];
}

class AuditRejectRecord extends AuditEvent {
  final String id;
  final String? reason;

  AuditRejectRecord({required this.id, this.reason});

  @override
  List<Object?> get props => [id, reason];
}

class AuditBatchApprove extends AuditEvent {
  final List<String> ids;

  AuditBatchApprove({required this.ids});

  @override
  List<Object?> get props => [ids];
}

class AuditBatchReject extends AuditEvent {
  final List<String> ids;
  final String? reason;

  AuditBatchReject({required this.ids, this.reason});

  @override
  List<Object?> get props => [ids, reason];
}

class AuditMergeDuplicates extends AuditEvent {
  final List<String> ids;

  AuditMergeDuplicates({required this.ids});

  @override
  List<Object?> get props => [ids];
}

class AuditConfirmTransfer extends AuditEvent {
  final String expenseId;
  final String incomeId;

  AuditConfirmTransfer({required this.expenseId, required this.incomeId});

  @override
  List<Object?> get props => [expenseId, incomeId];
}

// States
abstract class AuditState extends Equatable {
  @override
  List<Object?> get props => [];
}

class AuditInitial extends AuditState {}

class AuditLoading extends AuditState {}

class AuditPendingLoaded extends AuditState {
  final List<Transaction> records;

  AuditPendingLoaded({required this.records});

  @override
  List<Object?> get props => records.map((r) => r.id).toList();
}

class AuditDuplicatesLoaded extends AuditState {
  final List<DuplicateGroup> duplicates;

  AuditDuplicatesLoaded({required this.duplicates});

  @override
  List<Object?> get props => duplicates.map((d) => d.transactions.map((t) => t.id).toList()).toList();
}

class AuditSuccess extends AuditState {
  final String message;

  AuditSuccess({required this.message});

  @override
  List<Object?> get props => [message];
}

class AuditError extends AuditState {
  final String message;

  AuditError({required this.message});

  @override
  List<Object?> get props => [message];
}

// BLoC
class AuditBloc extends Bloc<AuditEvent, AuditState> {
  final AuditService _auditService;

  AuditBloc(this._auditService) : super(AuditInitial()) {
    on<AuditLoadPending>(_onLoadPending);
    on<AuditLoadDuplicates>(_onLoadDuplicates);
    on<AuditApproveRecord>(_onApproveRecord);
    on<AuditRejectRecord>(_onRejectRecord);
    on<AuditBatchApprove>(_onBatchApprove);
    on<AuditBatchReject>(_onBatchReject);
    on<AuditMergeDuplicates>(_onMergeDuplicates);
    on<AuditConfirmTransfer>(_onConfirmTransfer);
  }

  Future<void> _onLoadPending(
    AuditLoadPending event,
    Emitter<AuditState> emit,
  ) async {
    emit(AuditLoading());
    try {
      final records = await _auditService.getPendingRecords();
      emit(AuditPendingLoaded(records: records));
    } catch (e) {
      emit(AuditError(message: e.toString()));
    }
  }

  Future<void> _onLoadDuplicates(
    AuditLoadDuplicates event,
    Emitter<AuditState> emit,
  ) async {
    emit(AuditLoading());
    try {
      final duplicates = await _auditService.getDuplicates();
      emit(AuditDuplicatesLoaded(duplicates: duplicates));
    } catch (e) {
      emit(AuditError(message: e.toString()));
    }
  }

  Future<void> _onApproveRecord(
    AuditApproveRecord event,
    Emitter<AuditState> emit,
  ) async {
    try {
      await _auditService.approveRecord(
        event.id,
        newAmount: event.newAmount,
        newCategoryId: event.newCategoryId,
      );
      emit(AuditSuccess(message: '记录已确认'));
      add(AuditLoadPending());
    } catch (e) {
      emit(AuditError(message: e.toString()));
    }
  }

  Future<void> _onRejectRecord(
    AuditRejectRecord event,
    Emitter<AuditState> emit,
  ) async {
    try {
      await _auditService.rejectRecord(event.id, reason: event.reason);
      emit(AuditSuccess(message: '记录已拒绝'));
      add(AuditLoadPending());
    } catch (e) {
      emit(AuditError(message: e.toString()));
    }
  }

  Future<void> _onBatchApprove(
    AuditBatchApprove event,
    Emitter<AuditState> emit,
  ) async {
    emit(AuditLoading());
    try {
      await _auditService.batchApprove(event.ids);
      emit(AuditSuccess(message: '已批量确认 ${event.ids.length} 条记录'));
      add(AuditLoadPending());
    } catch (e) {
      emit(AuditError(message: e.toString()));
    }
  }

  Future<void> _onBatchReject(
    AuditBatchReject event,
    Emitter<AuditState> emit,
  ) async {
    emit(AuditLoading());
    try {
      await _auditService.batchReject(event.ids, reason: event.reason);
      emit(AuditSuccess(message: '已批量拒绝 ${event.ids.length} 条记录'));
      add(AuditLoadPending());
    } catch (e) {
      emit(AuditError(message: e.toString()));
    }
  }

  Future<void> _onMergeDuplicates(
    AuditMergeDuplicates event,
    Emitter<AuditState> emit,
  ) async {
    try {
      await _auditService.mergeDuplicates(event.ids);
      emit(AuditSuccess(message: '重复记录已合并'));
      add(AuditLoadDuplicates());
    } catch (e) {
      emit(AuditError(message: e.toString()));
    }
  }

  Future<void> _onConfirmTransfer(
    AuditConfirmTransfer event,
    Emitter<AuditState> emit,
  ) async {
    try {
      await _auditService.confirmTransfer(event.expenseId, event.incomeId);
      emit(AuditSuccess(message: '已确认为转账'));
      add(AuditLoadPending());
    } catch (e) {
      emit(AuditError(message: e.toString()));
    }
  }
}
