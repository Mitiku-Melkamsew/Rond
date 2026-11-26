import 'package:equatable/equatable.dart';

import '../../../members/domain/entities/app_user.dart';
import '../../domain/entities/schedule_data.dart';

class AddGuardState extends Equatable {
  const AddGuardState({
    this.loading = true,
    this.data = const GuardPickerData([], []),
    this.showOthers = false,
    this.query = '',
  });

  final bool loading;
  final GuardPickerData data;
  final bool showOthers;
  final String query;

  List<({AppUser user, String homePlace})> get filteredRows {
    final q = query.toLowerCase();
    bool match(AppUser u) =>
        u.displayName.toLowerCase().contains(q) || u.phone.contains(query);
    return showOthers
        ? [
            for (final o in data.others)
              if (match(o.user)) (user: o.user, homePlace: o.homePlace),
          ]
        : [
            for (final u in data.members)
              if (match(u)) (user: u, homePlace: ''),
          ];
  }

  AddGuardState copyWith({
    bool? loading,
    GuardPickerData? data,
    bool? showOthers,
    String? query,
  }) => AddGuardState(
    loading: loading ?? this.loading,
    data: data ?? this.data,
    showOthers: showOthers ?? this.showOthers,
    query: query ?? this.query,
  );

  @override
  List<Object?> get props => [loading, data, showOthers, query];
}
