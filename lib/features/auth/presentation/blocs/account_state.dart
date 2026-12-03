import 'package:equatable/equatable.dart';

import '../../../alarms/domain/entities/account_data.dart';

class AccountState extends Equatable {
  const AccountState({
    this.loading = true,
    this.data,
    this.busy = false,
    this.feedback,
    this.isError = false,
    this.alarmSetupIncomplete = false,
  });

  final bool loading;
  final AccountData? data;
  final bool busy;
  final String? feedback;
  final bool isError;
  final bool alarmSetupIncomplete;

  AccountState copyWith({
    bool? loading,
    AccountData? data,
    bool clearData = false,
    bool? busy,
    String? feedback,
    bool clearFeedback = false,
    bool? isError,
    bool? alarmSetupIncomplete,
  }) => AccountState(
    loading: loading ?? this.loading,
    data: clearData ? null : (data ?? this.data),
    busy: busy ?? this.busy,
    feedback: clearFeedback ? null : (feedback ?? this.feedback),
    isError: isError ?? this.isError,
    alarmSetupIncomplete: alarmSetupIncomplete ?? this.alarmSetupIncomplete,
  );

  @override
  List<Object?> get props => [
    loading,
    data,
    busy,
    feedback,
    isError,
    alarmSetupIncomplete,
  ];
}
