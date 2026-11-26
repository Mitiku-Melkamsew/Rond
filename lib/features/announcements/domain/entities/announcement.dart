import 'package:equatable/equatable.dart';

class Announcement extends Equatable {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.placeId,
  });

  final String id;
  final String? placeId; // null = all places
  final String title;
  final String body;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, placeId, title, body, createdAt];
}
