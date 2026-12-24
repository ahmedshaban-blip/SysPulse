import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import 'scm_constants.dart';
import 'scm_service_config.dart';

/// One service exactly as the service control manager reports it.
class RawServiceRecord {
  const RawServiceRecord({
    required this.name,
    required this.displayName,
    required this.stateCode,
    required this.serviceType,
    required this.processId,
    required this.config,
  });

  final String name;
  final String displayName;
  final int stateCode;
  final int serviceType;
  final int processId;
  final RawServiceConfig config;
}

/// Read side of the SCM: one call enumerates every Win32 service, then one
/// cheap query per service fills in startup type, logon account and path.
///
/// Enumeration and state are readable without elevation. Service *config* is
/// not always: a standard user gets ERROR_ACCESS_DENIED for many services, and
/// those records come back with [RawServiceConfig.unreadable] instead of being
/// dropped, so the list stays complete.
class ScmServiceApi {
  const ScmServiceApi();

  List<RawServiceRecord> enumerate() {
    if (!Platform.isWindows) return const <RawServiceRecord>[];
    final int manager = OpenSCManager(
      nullptr,
      nullptr,
      ScmConstants.scManagerConnect | ScmConstants.scManagerEnumerate,
    );
    if (manager == 0) return const <RawServiceRecord>[];
    try {
      return _enumerateAll(manager);
    } finally {
      CloseServiceHandle(manager);
    }
  }

  List<RawServiceRecord> _enumerateAll(int manager) {
    final Pointer<Uint32> needed = calloc<Uint32>();
    final Pointer<Uint32> returned = calloc<Uint32>();
    final Pointer<Uint32> resume = calloc<Uint32>();
    var bufferSize = 64 * 1024;
    Pointer<Uint8> buffer = calloc<Uint8>(bufferSize);
    try {
      var ok = 0;
      for (var attempt = 0; attempt < 6; attempt++) {
        ok = EnumServicesStatusEx(
          manager,
          ScmConstants.scEnumProcessInfo,
          ScmConstants.serviceWin32,
          ScmConstants.serviceStateAll,
          buffer,
          bufferSize,
          needed,
          returned,
          resume,
          nullptr,
        );
        if (ok != 0) break;
        if (GetLastError() != ScmConstants.errorMoreData)
          return const <RawServiceRecord>[];
        bufferSize = needed.value + 16 * 1024;
        calloc.free(buffer);
        buffer = calloc<Uint8>(bufferSize);
      }
      if (ok == 0) return const <RawServiceRecord>[];

      final Pointer<ENUM_SERVICE_STATUS_PROCESS> entries =
          buffer.cast<ENUM_SERVICE_STATUS_PROCESS>();
      final records = <RawServiceRecord>[];
      for (var index = 0; index < returned.value; index++) {
        final record = _readEntry(manager, entries.elementAt(index).ref);
        if (record != null) records.add(record);
      }
      return records;
    } finally {
      calloc.free(buffer);
      calloc.free(needed);
      calloc.free(returned);
      calloc.free(resume);
    }
  }

  RawServiceRecord? _readEntry(int manager, ENUM_SERVICE_STATUS_PROCESS entry) {
    final String name = entry.lpServiceName.toDartString();
    final Pointer<Utf16> namePointer = name.toNativeUtf16();
    int service = OpenService(
      manager,
      namePointer,
      ScmConstants.serviceQueryConfig | ScmConstants.serviceQueryStatus,
    );
    if (service == 0) {
      service =
          OpenService(manager, namePointer, ScmConstants.serviceQueryStatus);
    }
    calloc.free(namePointer);
    if (service == 0) return null;
    try {
      final int type = entry.ServiceStatusProcess.dwServiceType;
      return RawServiceRecord(
        name: name,
        displayName: entry.lpDisplayName.toDartString(),
        stateCode: entry.ServiceStatusProcess.dwCurrentState,
        serviceType: type,
        processId: entry.ServiceStatusProcess.dwProcessId,
        config: readServiceConfig(service),
      );
    } finally {
      CloseServiceHandle(service);
    }
  }
}
