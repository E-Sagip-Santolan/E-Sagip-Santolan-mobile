import 'api_exception.dart';
import 'attendance_repository.dart';

class MockAttendanceRepository implements AttendanceRepository {
  static const String validMockCode = '123456';

  int _nextId = 100;

  final List<Map<String, dynamic>> _records = [
    {
      'id': 1,
      'signup_id': 1,
      'operation_id': 901,
      'operation_title': 'Evacuation Center Support',
      'operation_starts_at': DateTime.now()
          .subtract(const Duration(days: 6, hours: 5))
          .toIso8601String(),
      'checkin_at': DateTime.now()
          .subtract(const Duration(days: 6, hours: 5))
          .toIso8601String(),
      'checkout_at': DateTime.now()
          .subtract(const Duration(days: 6, hours: 0, minutes: 30))
          .toIso8601String(),
      'status': 'confirmed',
      'source': 'app',
      'hours': 4.5,
    },
    {
      'id': 2,
      'signup_id': 2,
      'operation_id': 902,
      'operation_title': 'Family Relief Packing',
      'operation_starts_at': DateTime.now()
          .subtract(const Duration(days: 12, hours: 3))
          .toIso8601String(),
      'checkin_at': DateTime.now()
          .subtract(const Duration(days: 12, hours: 3))
          .toIso8601String(),
      'checkout_at': DateTime.now()
          .subtract(const Duration(days: 12))
          .toIso8601String(),
      'status': 'confirmed',
      'source': 'app',
      'hours': 3.0,
    },
  ];

  static const Map<int, String> _mockOperationTitles = {
    1: 'Flood Relief Distribution',
    2: 'Community Evacuation Drill',
    3: 'Post-Flood Medical Mission',
  };

  @override
  Future<Map<String, dynamic>> checkIn(
    int operationId,
    String code, {
    bool recordedOffline = false,
    String? clientRecordedAt,
  }) async {
    final trimmedCode = code.trim();

    if (trimmedCode.length != 6 || !RegExp(r'^\d{6}$').hasMatch(trimmedCode)) {
      throw ApiException(
        message: 'Please enter a valid 6-digit code.',
        fieldErrors: const {
          'code': ['Please enter a valid 6-digit code.'],
        },
        statusCode: 422,
      );
    }

    final existingIndex =
        _records.indexWhere((r) => r['operation_id'] == operationId);
    if (existingIndex != -1) {
      final existing = _records[existingIndex];
      if (recordedOffline &&
          clientRecordedAt != null &&
          existing['client_recorded_at'] == clientRecordedAt &&
          trimmedCode == validMockCode) {
        return Map<String, dynamic>.from(existing);
      }
      throw ApiException(
        message: 'You have already checked in for this operation.',
        statusCode: 409,
      );
    }

    if (trimmedCode != validMockCode) {
      throw ApiException(
        message: 'That code is not correct.',
        fieldErrors: const {
          'code': ['That code is not correct.'],
        },
        statusCode: 422,
      );
    }

    final now = DateTime.now();
    final effectiveCheckin =
        (recordedOffline && clientRecordedAt != null)
            ? clientRecordedAt
            : now.toIso8601String();
    final record = <String, dynamic>{
      'id': _nextId++,
      'signup_id': operationId * 10,
      'operation_id': operationId,
      'operation_title':
          _mockOperationTitles[operationId] ?? 'Operation #$operationId',
      'operation_starts_at': now.toIso8601String(),
      'checkin_at': effectiveCheckin,
      'checkout_at': null,
      'status': 'pending',
      'source': 'app',
      'hours': 0.0,
      'recorded_offline': recordedOffline,
      'client_recorded_at': recordedOffline ? clientRecordedAt : null,
      'client_checkout_at': null,
      'synced_at': recordedOffline ? now.toIso8601String() : null,
    };

    _records.insert(0, record);
    return Map<String, dynamic>.from(record);
  }

  @override
  Future<Map<String, dynamic>> checkOut(
    int operationId, {
    bool recordedOffline = false,
    String? clientCheckoutAt,
  }) async {
    final index = _records.indexWhere((r) => r['operation_id'] == operationId);
    if (index == -1) {
      throw ApiException(
        message: 'You have not checked in for this operation.',
        statusCode: 409,
      );
    }

    final record = _records[index];
    if (record['checkout_at'] != null) {
      if (recordedOffline &&
          clientCheckoutAt != null &&
          record['client_checkout_at'] == clientCheckoutAt) {
        return Map<String, dynamic>.from(record);
      }
      throw ApiException(
        message: 'You have already checked out of this operation.',
        statusCode: 409,
      );
    }

    final now = DateTime.now();
    record['checkout_at'] =
        (recordedOffline && clientCheckoutAt != null)
            ? clientCheckoutAt
            : now.toIso8601String();
    record['hours'] = 0.0;
    if (recordedOffline) {
      record['recorded_offline'] = true;
      record['client_checkout_at'] = clientCheckoutAt;
      record['synced_at'] = now.toIso8601String();
    }

    return Map<String, dynamic>.from(record);
  }

  @override
  Future<Map<String, dynamic>> history() async {
    final copied = _records.map((r) => Map<String, dynamic>.from(r)).toList();
    double total = 0;
    for (final r in copied) {
      if (r['status'] == 'confirmed') {
        total += (r['hours'] as num?)?.toDouble() ?? 0.0;
      }
    }

    return {
      'records': copied,
      'total_hours': double.parse(total.toStringAsFixed(2)),
    };
  }
}
