/// Helper for structured full name fields (`last_name`, `first_name`,
/// `middle_name`, `name_extension`) while maintaining backward-compatible `name`.
class StructuredName {
  final String firstName;
  final String middleName;
  final String lastName;
  final String nameExtension;

  const StructuredName({
    this.firstName = '',
    this.middleName = '',
    this.lastName = '',
    this.nameExtension = '',
  });

  static const List<String> extensions = [
    '',
    'Jr.',
    'Sr.',
    'II',
    'III',
    'IV',
    'V',
  ];

  static String compose({
    required String firstName,
    String middleName = '',
    required String lastName,
    String nameExtension = '',
  }) {
    final parts = <String>[
      firstName.trim(),
      if (middleName.trim().isNotEmpty) middleName.trim(),
      lastName.trim(),
      if (nameExtension.trim().isNotEmpty) nameExtension.trim(),
    ].where((p) => p.isNotEmpty).toList();
    return parts.join(' ');
  }

  /// Parses structured name fields from a user map, falling back to splitting
  /// legacy `name` if structured fields are not yet populated.
  factory StructuredName.fromUser(Map<String, dynamic> user) {
    final first = user['first_name']?.toString().trim() ?? '';
    final middle = user['middle_name']?.toString().trim() ?? '';
    final last = user['last_name']?.toString().trim() ?? '';
    final ext = user['name_extension']?.toString().trim() ?? '';

    if (first.isNotEmpty || last.isNotEmpty) {
      return StructuredName(
        firstName: first,
        middleName: middle,
        lastName: last,
        nameExtension: ext,
      );
    }

    return StructuredName.fromFullName(user['name']?.toString() ?? '');
  }

  factory StructuredName.fromFullName(String fullName) {
    final cleaned = fullName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isEmpty) return const StructuredName();

    final tokens = cleaned.split(' ');
    var ext = '';
    if (tokens.length > 1) {
      final candidate = tokens.last;
      final normalized = candidate.replaceAll('.', '').toLowerCase();
      for (final known in extensions) {
        if (known.isNotEmpty &&
            known.replaceAll('.', '').toLowerCase() == normalized) {
          ext = known;
          tokens.removeLast();
          break;
        }
      }
    }

    if (tokens.length == 1) {
      return StructuredName(firstName: tokens.first, nameExtension: ext);
    }
    if (tokens.length == 2) {
      return StructuredName(
        firstName: tokens.first,
        lastName: tokens.last,
        nameExtension: ext,
      );
    }

    return StructuredName(
      firstName: tokens.first,
      middleName: tokens.sublist(1, tokens.length - 1).join(' '),
      lastName: tokens.last,
      nameExtension: ext,
    );
  }
}
