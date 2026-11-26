import 'package:equatable/equatable.dart';

import '../../../members/domain/entities/app_user.dart';
import 'place.dart';

class PlaceAdminItem extends Equatable {
  const PlaceAdminItem(this.place, this.slotCount, this.coordinators);

  final Place place;
  final int slotCount;
  final List<AppUser> coordinators;

  @override
  List<Object?> get props => [place, slotCount, coordinators];
}
