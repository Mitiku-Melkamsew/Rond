import 'package:equatable/equatable.dart';

import '../../domain/entities/place_detail_data.dart';

class PlaceDetailState extends Equatable {
  const PlaceDetailState({this.loading = true, this.data});

  final bool loading;
  final PlaceDetailData? data;

  @override
  List<Object?> get props => [loading, data];
}
