import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:core/core.dart';
import '../../domain/usecases/get_recent_customers.dart';
import '../../domain/usecases/add_measurement.dart';
import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final GetRecentCustomers getRecentCustomers;
  final AddMeasurement addMeasurement;

  HomeBloc({
    required this.getRecentCustomers,
    required this.addMeasurement,
  }) : super(HomeInitial()) {
    on<LoadRecentCustomers>(_onLoadRecentCustomers);
    on<AddMeasurementEvent>(_onAddMeasurement);
  }

  Future<void> _onLoadRecentCustomers(
    LoadRecentCustomers event,
    Emitter<HomeState> emit,
  ) async {
    emit(HomeLoading());

    final result = await getRecentCustomers(NoParams());

    result.fold(
      (failure) => emit(HomeError(_mapFailureToMessage(failure))),
      (customers) => emit(HomeLoaded(customers: customers)),
    );
  }

  Future<void> _onAddMeasurement(
    AddMeasurementEvent event,
    Emitter<HomeState> emit,
  ) async {
    emit(HomeLoading());

    final params = AddMeasurementParams(
      customerId: event.customerId,
      bust: event.bust,
      waist: event.waist,
      hips: event.hips,
      hipDrop: event.hipDrop,
    );

    final result = await addMeasurement(params);

    result.fold(
      (failure) => emit(HomeError(_mapFailureToMessage(failure))),
      (_) {
        // Reload customers after adding measurement
        add(LoadRecentCustomers());
      },
    );
  }

  String _mapFailureToMessage(Failure failure) {
    if (failure is CacheFailure) {
      return 'Lỗi lưu trữ dữ liệu';
    } else if (failure is ValidationFailure) {
      return failure.message;
    } else if (failure is NotFoundFailure) {
      return failure.message;
    }
    return 'Đã xảy ra lỗi không xác định';
  }
}
