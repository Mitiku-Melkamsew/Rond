import 'package:equatable/equatable.dart';

import '../../domain/entities/place_admin_item.dart';

class AdminPlacesState extends Equatable {
  const AdminPlacesState({
    this.loading = true,
    this.items = const [],
    this.error,
  });

  final bool loading;
  final List<PlaceAdminItem> items;
  final String? error;

  AdminPlacesState copyWith({
    bool? loading,
    List<PlaceAdminItem>? items,
    String? error,
    bool clearError = false,
  }) => AdminPlacesState(
    loading: loading ?? this.loading,
    items: items ?? this.items,
    error: clearError ? null : (error ?? this.error),
  );

  @override
  List<Object?> get props => [loading, items, error];
}
