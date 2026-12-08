import 'dart:convert';
import 'dart:io';

/// Reads a reference file from `seed/golden` at the repository root. Tests of
/// this package run with the package folder as the working directory.
Map<String, Object?> readGolden(String fileName) {
  final file = File('../../seed/golden/$fileName');
  return (jsonDecode(file.readAsStringSync()) as Map).cast<String, Object?>();
}

List<Map<String, Object?>> casesOf(Map<String, Object?> golden, String key) => [
  for (final c in golden[key]! as List) (c as Map).cast<String, Object?>(),
];
