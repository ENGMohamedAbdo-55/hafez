import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/get_dashboard_summary_usecase.dart';
import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit({required this._getDashboardSummary})
      : super(const DashboardState());

  final GetDashboardSummaryUseCase _getDashboardSummary;

  Future<void> loadDashboard() async {
    emit(state.copyWith(status: DashboardStatus.loading, clearError: true));
    final result = await _getDashboardSummary();
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: DashboardStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (summary) => emit(
        state.copyWith(
          status: DashboardStatus.loaded,
          summary: summary,
          clearError: true,
        ),
      ),
    );
  }
}
