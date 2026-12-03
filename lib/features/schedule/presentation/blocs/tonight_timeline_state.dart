import 'package:equatable/equatable.dart';

import '../../domain/entities/tonight_timeline_entry.dart';

class TonightTimelineState extends Equatable {
  const TonightTimelineState({
    this.loading = true,
    this.entries = const [],
  });

  final bool loading;
  final List<TonightTimelineEntry> entries;

  @override
  List<Object?> get props => [loading, entries];
}
