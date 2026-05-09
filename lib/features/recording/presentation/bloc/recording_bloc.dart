import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../core_data/domain/models/transaction.dart';
import '../../data/nlp/nlp_engine.dart';
import '../../domain/services/recording_service.dart';

// Events
abstract class RecordingEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class QuickRecordRequested extends RecordingEvent {
  final String input;
  final String userId;

  QuickRecordRequested({required this.input, required this.userId});

  @override
  List<Object?> get props => [input, userId];
}

class ManualRecordRequested extends RecordingEvent {
  final double amount;
  final TransactionType type;
  final String categoryId;
  final String accountId;
  final String? merchant;
  final String? note;
  final String userId;

  ManualRecordRequested({
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.accountId,
    this.merchant,
    this.note,
    required this.userId,
  });

  @override
  List<Object?> get props => [amount, type, categoryId, accountId, userId];
}

class NlpPreviewRequested extends RecordingEvent {
  final String input;

  NlpPreviewRequested({required this.input});

  @override
  List<Object?> get props => [input];
}

class RecordingReset extends RecordingEvent {}

// States
abstract class RecordingState extends Equatable {
  @override
  List<Object?> get props => [];
}

class RecordingInitial extends RecordingState {}

class RecordingLoading extends RecordingState {}

class NlpPreviewReady extends RecordingState {
  final ParseResult result;

  NlpPreviewReady({required this.result});

  @override
  List<Object?> get props => [result];
}

class RecordingSuccess extends RecordingState {
  final Transaction transaction;

  RecordingSuccess({required this.transaction});

  @override
  List<Object?> get props => [transaction.id];
}

class RecordingError extends RecordingState {
  final String message;

  RecordingError({required this.message});

  @override
  List<Object?> get props => [message];
}

// BLoC
class RecordingBloc extends Bloc<RecordingEvent, RecordingState> {
  final RecordingService _recordingService;

  RecordingBloc(this._recordingService) : super(RecordingInitial()) {
    on<QuickRecordRequested>(_onQuickRecord);
    on<ManualRecordRequested>(_onManualRecord);
    on<NlpPreviewRequested>(_onNlpPreview);
    on<RecordingReset>(_onReset);
  }

  Future<void> _onQuickRecord(
    QuickRecordRequested event,
    Emitter<RecordingState> emit,
  ) async {
    emit(RecordingLoading());
    try {
      final transaction = await _recordingService.quickRecord(
        event.input,
        event.userId,
      );
      emit(RecordingSuccess(transaction: transaction));
    } catch (e) {
      emit(RecordingError(message: e.toString()));
    }
  }

  Future<void> _onManualRecord(
    ManualRecordRequested event,
    Emitter<RecordingState> emit,
  ) async {
    emit(RecordingLoading());
    try {
      final transaction = await _recordingService.manualRecord(
        amount: event.amount,
        type: event.type,
        categoryId: event.categoryId,
        accountId: event.accountId,
        merchant: event.merchant,
        note: event.note,
        userId: event.userId,
      );
      emit(RecordingSuccess(transaction: transaction));
    } catch (e) {
      emit(RecordingError(message: e.toString()));
    }
  }

  Future<void> _onNlpPreview(
    NlpPreviewRequested event,
    Emitter<RecordingState> emit,
  ) async {
    final result = _recordingService.previewParse(event.input);
    emit(NlpPreviewReady(result: result));
  }

  void _onReset(RecordingReset event, Emitter<RecordingState> emit) {
    emit(RecordingInitial());
  }
}
