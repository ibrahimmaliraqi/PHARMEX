class VersionComparator {
  const VersionComparator._();

  /// Parses semantic versions like "1.2.3", "v1.2.3+10", "2.0" into [major, minor, patch].
  /// Returns null if the version string is empty or contains non-numeric segments.
  static List<int>? parseSemVer(String raw) {
    final cleaned = raw
        .trim()
        .replaceFirst(RegExp(r'^v', caseSensitive: false), '')
        .split('+')
        .first
        .split('-')
        .first;
    if (cleaned.isEmpty) return null;

    final parts = cleaned.split('.');
    if (parts.isEmpty || parts.length > 3) return null;

    final nums = <int>[];
    for (final part in parts) {
      if (!RegExp(r'^\d+$').hasMatch(part)) return null;
      nums.add(int.parse(part));
    }
    while (nums.length < 3) {
      nums.add(0);
    }
    return nums;
  }

  /// Compares two semantic version strings numerically.
  /// Returns -1 if a < b, 0 if equal (or invalid), 1 if a > b.
  static int compare(String a, String b) {
    final va = parseSemVer(a);
    final vb = parseSemVer(b);
    if (va == null || vb == null) return 0;

    for (var i = 0; i < 3; i++) {
      if (va[i] < vb[i]) return -1;
      if (va[i] > vb[i]) return 1;
    }
    return 0;
  }

  /// Validates that an update URL uses http or https and has a valid host.
  static bool isValidUpdateUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    final isHttp = uri.scheme == 'https' || uri.scheme == 'http';
    return isHttp && uri.host.trim().isNotEmpty;
  }
}
