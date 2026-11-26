import 'package:equatable/equatable.dart';

import '../../../../core/text/name_casing.dart';

class Place extends Equatable {
  const Place({
    required this.id,
    required this.name,
    required this.guardsPerSlot,
    required this.rotationAnchorDate,
  });

  final String id;
  final String name;
  final int guardsPerSlot;
  final DateTime rotationAnchorDate; // calendar date, UTC midnight

  String get displayName => NameCasing.titleCase(name);

  @override
  List<Object?> get props => [id, name, guardsPerSlot, rotationAnchorDate];
}
