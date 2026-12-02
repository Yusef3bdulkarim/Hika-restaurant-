int compareVersions(String a, String b) {
  final aParts = a.split('.').map(int.parse).toList();
  final bParts = b.split('.').map(int.parse).toList();
  for (var i = 0; i < 3; i++) {
    final diff = aParts[i] - bParts[i];
    if (diff != 0) return diff;
  }
  return 0;
}
