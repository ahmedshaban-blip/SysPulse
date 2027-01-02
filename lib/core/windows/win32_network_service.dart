import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

import 'network_speed.dart';

/// The interface table, as `iphlpapi!GetIfTable` fills it: a count and then
/// that many `MIB_IFROW` records back to back. The rows are read by offset
/// rather than by declaring the flexible array, which Dart FFI cannot express.
final class _MibIfTable extends Struct {
  @Uint32()
  external int dwNumEntries;
}

/// `MIB_IFROW`, 860 bytes. Only the fields this app reads are named; the rest
/// is here to keep the offsets right.
final class _MibIfRow extends Struct {
  @Array(256)
  external Array<Uint16> wszName;
  @Uint32()
  external int dwIndex;
  @Uint32()
  external int dwType;
  @Uint32()
  external int dwMtu;
  @Uint32()
  external int dwSpeed;
  @Uint32()
  external int dwPhysAddrLen;
  @Array(8)
  external Array<Uint8> bPhysAddr;
  @Uint32()
  external int dwAdminStatus;
  @Uint32()
  external int dwOperStatus;
  @Uint32()
  external int dwLastChange;
  @Uint32()
  external int dwInOctets;
  @Uint32()
  external int dwInUcastPkts;
  @Uint32()
  external int dwInNUcastPkts;
  @Uint32()
  external int dwInDiscards;
  @Uint32()
  external int dwInErrors;
  @Uint32()
  external int dwInUnknownProtos;
  @Uint32()
  external int dwOutOctets;
  @Uint32()
  external int dwOutUcastPkts;
  @Uint32()
  external int dwOutNUcastPkts;
  @Uint32()
  external int dwOutDiscards;
  @Uint32()
  external int dwOutErrors;
  @Uint32()
  external int dwOutQLen;
  @Uint32()
  external int dwDescrLen;
  @Array(256)
  external Array<Uint8> bDescr;
}

/// The row count sits in front of the rows; everything after it is `MIB_IFROW`
/// records, so this is the offset the first one starts at.
const int _rowsOffset = 4;

/// `MIB_IFROW` is 860 bytes on every Windows ABI; the size is checked by a test
/// so a wrong field in the struct above cannot silently read the wrong bytes.
const int mibIfRowBytes = 860;

/// The size Dart FFI actually laid out, so a test can prove the struct above
/// still matches the C one.
int mibIfRowLayoutSize() => sizeOf<_MibIfRow>();

typedef _GetIfTableNative = Uint32 Function(
  Pointer<Uint8> table,
  Pointer<Uint32> size,
  Int32 order,
);
typedef _GetIfTableDart = int Function(
  Pointer<Uint8> table,
  Pointer<Uint32> size,
  int order,
);

const int _noError = 0;
const int _insufficientBuffer = 122;

/// `IF_TYPE_SOFTWARE_LOOPBACK`. Loopback traffic never leaves the machine, so
/// counting it would report speed the user's network did not carry.
const int _loopbackType = 24;

/// `MIB_IF_OPER_STATUS_CONNECTED` and `_OPERATIONAL`: the only two states in
/// which an adapter is actually carrying traffic.
const Set<int> _connectedStates = <int>{4, 5};

/// Where the byte counters come from. Behind an interface so the sampler can be
/// tested without a network card.
abstract class NetworkCounterSource {
  /// Every connected, non-loopback adapter added together. Null when the
  /// counters could not be read at all, which is different from reading zero.
  NetworkCounters? read();
}

/// The real counters, through `iphlpapi!GetIfTable`.
///
/// `GetIfTable` reports 32-bit octet counters, which wrap on a busy adapter;
/// [counterDelta] takes the difference in the counter's own width, so a wrap
/// reads as a small positive number instead of a lost connection.
class Win32NetworkCounterSource implements NetworkCounterSource {
  Win32NetworkCounterSource();

  _GetIfTableDart? _getIfTable;
  bool _resolved = false;

  _GetIfTableDart? _resolve() {
    if (_resolved) return _getIfTable;
    _resolved = true;
    if (!Platform.isWindows) return null;
    try {
      _getIfTable = DynamicLibrary.open('iphlpapi.dll')
          .lookupFunction<_GetIfTableNative, _GetIfTableDart>('GetIfTable');
    } on Object {
      _getIfTable = null;
    }
    return _getIfTable;
  }

  @override
  NetworkCounters? read() {
    final _GetIfTableDart? getIfTable = _resolve();
    if (getIfTable == null) return null;

    final Pointer<Uint32> size = calloc<Uint32>();
    Pointer<Uint8>? buffer;
    try {
      // A null table asks for the size it would need.
      final int probe = getIfTable(nullptr, size, 1);
      if (probe != _insufficientBuffer && probe != _noError) return null;
      if (size.value < _rowsOffset) return null;
      buffer = calloc<Uint8>(size.value);
      if (getIfTable(buffer, size, 1) != _noError) return null;

      final Pointer<_MibIfTable> table = buffer.cast<_MibIfTable>();
      final int count = table.ref.dwNumEntries;
      final Pointer<_MibIfRow> rows =
          buffer.elementAt(_rowsOffset).cast<_MibIfRow>();
      final int capacity = (size.value - _rowsOffset) ~/ mibIfRowBytes;

      int received = 0;
      int sent = 0;
      for (int i = 0; i < count && i < capacity; i++) {
        final _MibIfRow row = rows.elementAt(i).ref;
        if (row.dwType == _loopbackType) continue;
        if (!_connectedStates.contains(row.dwOperStatus)) continue;
        received += row.dwInOctets;
        sent += row.dwOutOctets;
      }
      return NetworkCounters(received: received, sent: sent);
    } finally {
      if (buffer != null) calloc.free(buffer);
      calloc.free(size);
    }
  }
}

/// Turns two counter readings into a rate. Holds the previous reading and its
/// time, so every surface that asks gets the speed since it last asked.
class NetworkSpeedSampler {
  NetworkSpeedSampler({NetworkCounterSource? source, DateTime Function()? now})
      : _source = source ?? Win32NetworkCounterSource(),
        _now = now ?? DateTime.now;

  final NetworkCounterSource _source;
  final DateTime Function() _now;

  NetworkCounters? _previous;
  DateTime? _previousAt;

  /// The speed since the last call, or zero on the first call (there is nothing
  /// to compare against yet) and when the counters cannot be read.
  NetworkSpeedStats sample() {
    final DateTime at = _now();
    final NetworkCounters? current = _source.read();
    if (current == null) {
      _previous = null;
      _previousAt = null;
      return const NetworkSpeedStats();
    }
    final NetworkCounters? previous = _previous;
    final DateTime? previousAt = _previousAt;
    _previous = current;
    _previousAt = at;
    if (previous == null || previousAt == null) {
      return const NetworkSpeedStats();
    }
    return speedBetween(previous, current, at.difference(previousAt));
  }
}
