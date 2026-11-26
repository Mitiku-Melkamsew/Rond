import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../places/domain/entities/place_admin_item.dart';
import '../../../places/domain/usecases/watch_place_admin_items.dart';
import 'manage_dashboard_event.dart';
import 'manage_dashboard_state.dart';

class ManageDashboardBloc
    extends Bloc<ManageDashboardEvent, ManageDashboardState> {
  ManageDashboardBloc(this._watchPlaceAdminItems)
    : super(const ManageDashboardState()) {
    on<ManageDashboardStarted>(_onStarted);
  }

  final WatchPlaceAdminItems _watchPlaceAdminItems;

  Future<void> _onStarted(
    ManageDashboardStarted event,
    Emitter<ManageDashboardState> emit,
  ) => emit.forEach<List<PlaceAdminItem>>(
    _watchPlaceAdminItems(),
    onData: (items) => ManageDashboardState(loading: false, items: items),
  );
}
