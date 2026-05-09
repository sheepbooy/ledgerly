import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/engines/report_engine.dart';
import '../../domain/services/report_service.dart';

// Events
abstract class ReportEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class ReportLoadOverview extends ReportEvent {
  final String month;

  ReportLoadOverview({required this.month});

  @override
  List<Object?> get props => [month];
}

class ReportLoadTrend extends ReportEvent {
  final DateTime start;
  final DateTime end;

  ReportLoadTrend({required this.start, required this.end});

  @override
  List<Object?> get props => [start, end];
}

class ReportLoadCategoryStats extends ReportEvent {
  final DateTime start;
  final DateTime end;

  ReportLoadCategoryStats({required this.start, required this.end});

  @override
  List<Object?> get props => [start, end];
}

class ReportLoadInsights extends ReportEvent {
  final String month;

  ReportLoadInsights({required this.month});

  @override
  List<Object?> get props => [month];
}

class ReportExportCsv extends ReportEvent {
  final DateTime start;
  final DateTime end;

  ReportExportCsv({required this.start, required this.end});

  @override
  List<Object?> get props => [start, end];
}

// States
abstract class ReportState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ReportInitial extends ReportState {}

class ReportLoading extends ReportState {}

class ReportOverviewLoaded extends ReportState {
  final MonthlyOverview overview;

  ReportOverviewLoaded({required this.overview});

  @override
  List<Object?> get props => [overview.month];
}

class ReportTrendLoaded extends ReportState {
  final TrendData trend;

  ReportTrendLoaded({required this.trend});

  @override
  List<Object?> get props => [trend.days.length];
}

class ReportCategoryStatsLoaded extends ReportState {
  final List<CategoryStat> stats;

  ReportCategoryStatsLoaded({required this.stats});

  @override
  List<Object?> get props => stats.map((s) => s.categoryId).toList();
}

class ReportInsightsLoaded extends ReportState {
  final List<Insight> insights;

  ReportInsightsLoaded({required this.insights});

  @override
  List<Object?> get props => insights.map((i) => i.title).toList();
}

class ReportExportSuccess extends ReportState {
  final String filePath;

  ReportExportSuccess({required this.filePath});

  @override
  List<Object?> get props => [filePath];
}

class ReportError extends ReportState {
  final String message;

  ReportError({required this.message});

  @override
  List<Object?> get props => [message];
}

// BLoC
class ReportBloc extends Bloc<ReportEvent, ReportState> {
  final ReportService _reportService;

  ReportBloc(this._reportService) : super(ReportInitial()) {
    on<ReportLoadOverview>(_onLoadOverview);
    on<ReportLoadTrend>(_onLoadTrend);
    on<ReportLoadCategoryStats>(_onLoadCategoryStats);
    on<ReportLoadInsights>(_onLoadInsights);
    on<ReportExportCsv>(_onExportCsv);
  }

  Future<void> _onLoadOverview(
    ReportLoadOverview event,
    Emitter<ReportState> emit,
  ) async {
    emit(ReportLoading());
    try {
      final overview = await _reportService.getMonthlyOverview(event.month);
      emit(ReportOverviewLoaded(overview: overview));
    } catch (e) {
      emit(ReportError(message: e.toString()));
    }
  }

  Future<void> _onLoadTrend(
    ReportLoadTrend event,
    Emitter<ReportState> emit,
  ) async {
    emit(ReportLoading());
    try {
      final trend = await _reportService.getTrend(event.start, event.end);
      emit(ReportTrendLoaded(trend: trend));
    } catch (e) {
      emit(ReportError(message: e.toString()));
    }
  }

  Future<void> _onLoadCategoryStats(
    ReportLoadCategoryStats event,
    Emitter<ReportState> emit,
  ) async {
    emit(ReportLoading());
    try {
      final stats = await _reportService.getCategoryStats(
        event.start,
        event.end,
      );
      emit(ReportCategoryStatsLoaded(stats: stats));
    } catch (e) {
      emit(ReportError(message: e.toString()));
    }
  }

  Future<void> _onLoadInsights(
    ReportLoadInsights event,
    Emitter<ReportState> emit,
  ) async {
    try {
      final insights = await _reportService.getInsights(event.month);
      emit(ReportInsightsLoaded(insights: insights));
    } catch (e) {
      emit(ReportError(message: e.toString()));
    }
  }

  Future<void> _onExportCsv(
    ReportExportCsv event,
    Emitter<ReportState> emit,
  ) async {
    emit(ReportLoading());
    try {
      final file = await _reportService.exportToCsv(event.start, event.end);
      emit(ReportExportSuccess(filePath: file.path));
    } catch (e) {
      emit(ReportError(message: e.toString()));
    }
  }
}
