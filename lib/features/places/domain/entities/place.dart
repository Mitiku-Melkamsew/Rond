import 'package:equatable/equatable.dart';

import '../../../../core/text/name_casing.dart';

class Place extends Equatable {
  const Place({required this.id, required this.name});

  final String id;
  final String name;

  String get displayName => NameCasing.titleCase(name);

  @override
  List<Object?> get props => [id, name];
}
