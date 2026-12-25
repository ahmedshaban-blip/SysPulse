/// Bytes as a person reads them, kept out of the widget so the screen carries
/// no literals of its own.
class ByteSize {
  const ByteSize._();

  static String format(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) return '${(bytes / 1024).round()} KB';
    return '$bytes B';
  }
}
