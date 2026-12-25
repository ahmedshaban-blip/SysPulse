/// Win32 service-control constants used by the Services Manager.
///
/// Values come from winsvc.h and are stable ABI. Declaring them here keeps the
/// service layer independent of the generated `win32` bindings, which do not
/// export every constant this feature needs.
class ScmConstants {
  const ScmConstants._();

  // Access rights for OpenSCManager.
  static const int scManagerConnect = 0x0001;
  static const int scManagerEnumerate = 0x0004;

  // Access rights for OpenService.
  static const int serviceQueryConfig = 0x0001;
  static const int serviceChangeConfig = 0x0002;
  static const int serviceQueryStatus = 0x0004;
  static const int serviceStart = 0x0010;
  static const int serviceStop = 0x0020;

  // EnumServicesStatusEx filters.
  static const int scEnumProcessInfo = 0;
  static const int serviceWin32 = 0x00000030;
  static const int serviceStateAll = 0x00000003;

  // Service types, used to keep drivers out of the list.
  static const int serviceKernelDriver = 0x00000001;
  static const int serviceFileSystemDriver = 0x00000002;
  static const int serviceWin32OwnProcess = 0x00000010;
  static const int serviceWin32ShareProcess = 0x00000020;

  // Start types (dwStartType).
  static const int startBoot = 0;
  static const int startSystem = 1;
  static const int startAuto = 2;
  static const int startDemand = 3;
  static const int startDisabled = 4;

  // Service states (dwCurrentState).
  static const int stateStopped = 1;
  static const int stateStartPending = 2;
  static const int stateStopPending = 3;
  static const int stateRunning = 4;
  static const int stateContinuePending = 5;
  static const int statePausePending = 6;
  static const int statePaused = 7;

  // Controls and query info levels.
  static const int controlStop = 0x00000001;
  static const int controlInterrogate = 0x00000004;
  static const int configDelayedAutoStartInfo = 1;
  static const int statusProcessInfo = 0;
  static const int noChange = 0xFFFFFFFF;

  // Win32 error codes that change what the UI says.
  static const int errorAccessDenied = 5;
  static const int errorInsufficientBuffer = 122;
  static const int errorMoreData = 234;
  static const int errorDependentServicesRunning = 1051;
  static const int errorServiceAlreadyRunning = 1056;
  static const int errorServiceDisabled = 1058;
  static const int errorServiceDoesNotExist = 1060;
  static const int errorServiceCannotAcceptCtrl = 1061;

  /// The service does not implement this control at all: the same answer to the
  /// user as a refusal.
  static const int errorInvalidServiceControl = 1052;
  static const int errorServiceNotActive = 1062;
}
