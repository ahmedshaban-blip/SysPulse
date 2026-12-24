import 'package:equatable/equatable.dart';

class AdvancedSettings extends Equatable {
  const AdvancedSettings({this.diagnosticsEnabled = false});

  final bool diagnosticsEnabled;

  AdvancedSettings copyWith({bool? diagnosticsEnabled}) => AdvancedSettings(
        diagnosticsEnabled: diagnosticsEnabled ?? this.diagnosticsEnabled,
      );

  @override
  List<Object?> get props => <Object?>[diagnosticsEnabled];
}
