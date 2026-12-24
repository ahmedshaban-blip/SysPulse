import '../../../settings/domain/entities/app_language.dart';
import 'port_strings_ar.dart';
import 'port_strings_en.dart';

/// Every word the port monitor says. `{n}`, `{app}`, `{pid}` and `{port}` are
/// filled in by the caller, so the Arabic sentence keeps its own order.
class PortStrings {
  const PortStrings({
    required this.searchHint,
    required this.listeningTab,
    required this.activeTab,
    required this.allTab,
    required this.refresh,
    required this.scanning,
    required this.processColumn,
    required this.portProto,
    required this.localPort,
    required this.remoteEndpoint,
    required this.state,
    required this.devPort,
    required this.appAndPid,
    required this.protected,
    required this.killPid,
    required this.freedPort,
  });

  final String searchHint;
  final String listeningTab;
  final String activeTab;
  final String allTab;
  final String refresh;
  final String scanning;
  final String processColumn;
  final String portProto;
  final String localPort;
  final String remoteEndpoint;
  final String state;
  final String devPort;

  /// `{app}` and `{pid}`.
  final String appAndPid;
  final String protected;
  final String killPid;

  /// `{port}`, `{app}` and `{pid}`.
  final String freedPort;

  static PortStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicPortStrings;
      case AppLanguage.english:
        return englishPortStrings;
    }
  }
}
