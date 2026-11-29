
class ApiException implements Exception {
  final String message;
  final Map<String, List<String>> fieldErrors;
  final int? statusCode;

  ApiException({
    required this.message,
    this.fieldErrors = const {},
    this.statusCode,
  });

  factory ApiException.fromJson(
    Map<String, dynamic> json, {
    int? statusCode,
  }) {
    final rawErrors = json['errors'] as Map<String, dynamic>? ?? {};

    final fieldErrors = <String, List<String>>{};

    rawErrors.forEach((key, value) {
      if (value is List) {
        fieldErrors[key] = value.map((e) => e.toString()).toList();
      } else {
        fieldErrors[key] = [value.toString()];
      }
    });

    return ApiException(
      message: json['message']?.toString() ?? 'Something went wrong.',
      fieldErrors: fieldErrors,
      statusCode: statusCode,
    );
  }

  String? errorFor(String field) {
    return fieldErrors[field]?.first;
  }

  @override
  String toString() => message;
}
