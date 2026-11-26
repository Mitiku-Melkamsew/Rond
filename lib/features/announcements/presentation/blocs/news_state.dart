import 'package:equatable/equatable.dart';

import '../../domain/entities/feed_item.dart';

class NewsState extends Equatable {
  const NewsState({this.loading = true, this.items = const [], this.error});

  final bool loading;
  final List<FeedItem> items;
  final String? error;

  NewsState copyWith({
    bool? loading,
    List<FeedItem>? items,
    String? error,
    bool clearError = false,
  }) => NewsState(
    loading: loading ?? this.loading,
    items: items ?? this.items,
    error: clearError ? null : (error ?? this.error),
  );

  @override
  List<Object?> get props => [loading, items, error];
}
