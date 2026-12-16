import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Generates a multi-resolution Windows `.ico` file (`16x16`, `32x32`, `48x48`, `256x256`)
/// branded in Quvlox Core Telemetry (`@quvlox_studio`) colors:
/// - Canvas: Deep Obsidian `#081217` rounded squircle
/// - Border: Teal `#0F4C5C` -> Emerald `#16A37F` gradient ring
/// - Pulse Waveform: Crisp `#16A37F` / `#22D3EE` telemetry heartbeat
class SysPulseIconBuilder {
  const SysPulseIconBuilder._();

  static Uint8List buildMultiResIco() {
    const sizes = <int>[16, 32, 48, 256];
    final frames = <Uint8List>[];
    for (final size in sizes) {
      frames.add(_renderDibBmpFrame(size));
    }

    const headerSize = 6;
    const entrySize = 16;
    int offset = headerSize + (entrySize * sizes.length);

    final out = BytesBuilder();
    // ICONDIR header
    out.add(_u16(0)); // Reserved
    out.add(_u16(1)); // Type = 1 (ICO)
    out.add(_u16(sizes.length));

    for (int i = 0; i < sizes.length; i++) {
      final size = sizes[i];
      final data = frames[i];
      out.addByte(size >= 256 ? 0 : size); // Width (0 = 256)
      out.addByte(size >= 256 ? 0 : size); // Height (0 = 256)
      out.addByte(0); // Color palette count
      out.addByte(0); // Reserved
      out.add(_u16(1)); // Color planes
      out.add(_u16(32)); // Bits per pixel (RGBA)
      out.add(_u32(data.length)); // Image data size
      out.add(_u32(offset)); // Offset in file
      offset += data.length;
    }

    for (final frame in frames) {
      out.add(frame);
    }

    return out.toBytes();
  }

  /// Renders a 32-bit BGRA DIB (BITMAPINFOHEADER + pixel data + 1-bit AND mask)
  /// compatible with all Windows Shell, Explorer, Shortcut, and Tray APIs.
  static Uint8List _renderDibBmpFrame(int size) {
    final pixels = Uint8List(size * size * 4); // BGRA bottom-up
    final andRowStride = ((size + 31) ~/ 32) * 4;
    final andMask = Uint8List(andRowStride * size);

    final half = size / 2.0;
    final radius = size * 0.22;
    final borderThickness = math.max(1.5, size * 0.08);

    // Precompute polyline points for the SysPulse heartbeat waveform
    final wavePoints = <math.Point<double>>[
      math.Point<double>(size * 0.16, size * 0.54),
      math.Point<double>(size * 0.32, size * 0.54),
      math.Point<double>(size * 0.40, size * 0.30),
      math.Point<double>(size * 0.49, size * 0.72),
      math.Point<double>(size * 0.58, size * 0.24),
      math.Point<double>(size * 0.66, size * 0.60),
      math.Point<double>(size * 0.73, size * 0.48),
      math.Point<double>(size * 0.84, size * 0.48),
    ];
    final strokeRadius = math.max(1.2, size * 0.052);

    for (int y = 0; y < size; y++) {
      // DIB & AND mask rows are stored bottom-to-top
      final dibRow = size - 1 - y;
      for (int x = 0; x < size; x++) {
        final px = x + 0.5;
        final py = y + 0.5;

        // Signed distance to rounded rectangle
        final qx = (px - half).abs() - (half - radius - 0.5);
        final qy = (py - half).abs() - (half - radius - 0.5);
        final outsideDist = math.sqrt(
              math.pow(math.max(qx, 0.0), 2) + math.pow(math.max(qy, 0.0), 2),
            ) +
            math.min(math.max(qx, qy), 0.0) -
            radius;

        if (outsideDist > 1.0) {
          // Mark transparent pixel in 1-bit AND mask
          andMask[dibRow * andRowStride + (x >> 3)] |= (0x80 >> (x & 7));
          continue;
        }

        final edgeAlpha = (1.0 - outsideDist).clamp(0.0, 1.0);
        if (edgeAlpha < 0.25) {
          andMask[dibRow * andRowStride + (x >> 3)] |= (0x80 >> (x & 7));
        }

        final tDiag = ((x + y) / (2.0 * size)).clamp(0.0, 1.0);

        // Interior fill: #081217 -> #0F1E26
        int r = _lerpInt(0x08, 0x0F, tDiag);
        int g = _lerpInt(0x12, 0x1E, tDiag);
        int b = _lerpInt(0x17, 0x26, tDiag);

        // Outer Quvlox brand ring (#0F4C5C -> #16A37F)
        if (outsideDist > -borderThickness) {
          r = _lerpInt(0x0F, 0x16, tDiag);
          g = _lerpInt(0x4C, 0xA3, tDiag);
          b = _lerpInt(0x5C, 0x7F, tDiag);
        }

        // Distance to heartbeat polyline
        double minWaveDist = 1e9;
        for (int i = 0; i < wavePoints.length - 1; i++) {
          final d = _distToSegment(
            px,
            py,
            wavePoints[i].x,
            wavePoints[i].y,
            wavePoints[i + 1].x,
            wavePoints[i + 1].y,
          );
          if (d < minWaveDist) minWaveDist = d;
        }

        if (minWaveDist <= strokeRadius + 0.8) {
          final waveMix =
              ((strokeRadius + 0.8 - minWaveDist) / 1.2).clamp(0.0, 1.0);
          final wr = _lerpInt(0x16, 0x22, tDiag);
          final wg = _lerpInt(0xA3, 0xE6, tDiag);
          final wb = _lerpInt(0x7F, 0xB8, tDiag);
          r = _lerpInt(r, wr, waveMix);
          g = _lerpInt(g, wg, waveMix);
          b = _lerpInt(b, wb, waveMix);
        }

        final idx = (dibRow * size + x) * 4;
        pixels[idx] = b;
        pixels[idx + 1] = g;
        pixels[idx + 2] = r;
        pixels[idx + 3] = (edgeAlpha * 255).round();
      }
    }

    final out = BytesBuilder();
    // BITMAPINFOHEADER (40 bytes)
    out.add(_u32(40)); // biSize
    out.add(_i32(size)); // biWidth
    out.add(_i32(size * 2)); // biHeight (color + AND mask)
    out.add(_u16(1)); // biPlanes
    out.add(_u16(32)); // biBitCount
    out.add(_u32(0)); // biCompression (BI_RGB)
    out.add(_u32(pixels.length + andMask.length)); // biSizeImage
    out.add(_i32(0)); // biXPelsPerMeter
    out.add(_i32(0)); // biYPelsPerMeter
    out.add(_u32(0)); // biClrUsed
    out.add(_u32(0)); // biClrImportant
    out.add(pixels);
    out.add(andMask);

    return out.toBytes();
  }

  static double _distToSegment(
    double px,
    double py,
    double ax,
    double ay,
    double bx,
    double by,
  ) {
    final dx = bx - ax;
    final dy = by - ay;
    final lenSq = dx * dx + dy * dy;
    if (lenSq == 0) {
      return math.sqrt((px - ax) * (px - ax) + (py - ay) * (py - ay));
    }
    final t = (((px - ax) * dx + (py - ay) * dy) / lenSq).clamp(0.0, 1.0);
    final projX = ax + t * dx;
    final projY = ay + t * dy;
    return math.sqrt((px - projX) * (px - projX) + (py - projY) * (py - projY));
  }

  static int _lerpInt(int a, int b, double t) => (a + (b - a) * t).round();

  static Uint8List _u16(int v) =>
      Uint8List(2)..buffer.asByteData().setUint16(0, v, Endian.little);

  static Uint8List _u32(int v) =>
      Uint8List(4)..buffer.asByteData().setUint32(0, v, Endian.little);

  static Uint8List _i32(int v) =>
      Uint8List(4)..buffer.asByteData().setInt32(0, v, Endian.little);

  /// Ensures a valid `.ico` file exists at [targetPath] and returns it.
  static Future<String> ensureIcoFile(String targetPath) async {
    final file = File(targetPath);
    if (!await file.exists() || await file.length() < 100) {
      await file.parent.create(recursive: true);
      await file.writeAsBytes(buildMultiResIco(), flush: true);
    }
    return file.path;
  }
}
