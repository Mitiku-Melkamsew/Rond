import 'package:equatable/equatable.dart';

sealed class TonightTimelineEvent extends Equatable {
  const TonightTimelineEvent();
  @override
  List<Object?> get props => [];
}

class TonightTimelineStarted extends TonightTimelineEvent {
  const TonightTimelineStarted();
}
