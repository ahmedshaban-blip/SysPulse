import 'package:equatable/equatable.dart';

class DataSettings extends Equatable {
  const DataSettings({this.logRetentionDays = 30});

  final int logRetentionDays;

  DataSettings copyWith({int? logRetentionDays}) =>
      DataSettings(logRetentionDays: logRetentionDays ?? this.logRetentionDays);

  @override
  List<Object?> get props => <Object?>[logRetentionDays];
}
