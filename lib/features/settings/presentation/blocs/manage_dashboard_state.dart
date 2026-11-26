import 'package:equatable/equatable.dart';

import '../../../places/domain/entities/place_admin_item.dart';

class ManageDashboardState extends Equatable {
  const ManageDashboardState({this.loading = true, this.items = const []});
  final bool loading;
  final List<PlaceAdminItem> items;

  @override
  List<Object?> get props => [loading, items];
}
