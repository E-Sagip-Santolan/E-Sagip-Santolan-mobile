import 'operations_repository.dart';

class MockOperationsRepository implements OperationsRepository {
  final List<Map<String, dynamic>> _operations = [
    {
      'id': 1,
      'title': 'Flood Relief Distribution',
      'description':
          'Assist in organizing and distributing relief goods to families affected by flooding.',
      'location': 'Barangay Santolan Covered Court',
      'starts_at': DateTime.now()
          .subtract(const Duration(minutes: 30))
          .toIso8601String(),
      'ends_at': DateTime.now()
          .add(const Duration(hours: 3, minutes: 30))
          .toIso8601String(),
      'volunteer_slots': 20,
      'status': 'scheduled',
      'display_status': 'ongoing',
      'signed_up_count': 12,
      'remaining_slots': 8,
      'is_full': false,
      'is_signed_up': false,
      'safety_reminder':
          'Wear appropriate clothing, follow the team leader’s instructions, and handle relief goods carefully.',
      'safety_reminder_version': '1.0',
      'skills': [
        {'id': 1, 'name': 'Packing Relief Goods', 'category': 'Relief'},
        {'id': 2, 'name': 'Logistics', 'category': 'Operations'},
      ],
    },
    {
      'id': 2,
      'title': 'Community Evacuation Drill',
      'description':
          'Help guide residents during the community evacuation drill and assist designated safety personnel.',
      'location': 'Barangay Santolan Main Road',
      'starts_at': DateTime.now().add(const Duration(days: 4)).toIso8601String(),
      'ends_at': DateTime.now()
          .add(const Duration(days: 4, hours: 3))
          .toIso8601String(),
      'volunteer_slots': 15,
      'status': 'scheduled',
      'display_status': 'scheduled',
      'signed_up_count': 15,
      'remaining_slots': 0,
      'is_full': true,
      'is_signed_up': false,
      'safety_reminder':
          'Stay alert, follow evacuation procedures, and never block emergency access routes.',
      'safety_reminder_version': '1.0',
      'skills': [
        {'id': 3, 'name': 'First Aid', 'category': 'Medical'},
        {'id': 4, 'name': 'Crowd Management', 'category': 'Safety'},
      ],
    },
    {
      'id': 3,
      'title': 'Post-Flood Medical Mission',
      'description':
          'Support medical personnel in assisting residents after a flooding incident.',
      'location': 'Barangay Santolan Health Center',
      'starts_at': DateTime.now().add(const Duration(days: 6)).toIso8601String(),
      'ends_at': DateTime.now()
          .add(const Duration(days: 6, hours: 5))
          .toIso8601String(),
      'volunteer_slots': 25,
      'status': 'scheduled',
      'display_status': 'scheduled',
      'signed_up_count': 10,
      'remaining_slots': 15,
      'is_full': false,
      'is_signed_up': false,
      'safety_reminder':
          'Follow medical personnel’s instructions, observe hygiene protocols, and do not perform medical procedures without proper authorization.',
      'safety_reminder_version': '1.0',
      'skills': [
        {'id': 5, 'name': 'Basic First Aid', 'category': 'Medical'},
        {'id': 6, 'name': 'Community Assistance', 'category': 'Support'},
      ],
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> list() async {
    return _operations
        .where(
          (operation) =>
              operation['display_status'] == 'scheduled' ||
              operation['display_status'] == 'ongoing',
        )
        .map((operation) => Map<String, dynamic>.from(operation))
        .toList();
  }

  @override
  Future<Map<String, dynamic>> detail(int id) async {
    final operation = _findOperation(id);
    return Map<String, dynamic>.from(operation);
  }

  @override
  Future<Map<String, dynamic>> signup(
    int id, {
    required bool safetyAcknowledged,
    String? reminderVersion,
  }) async {
    final operation = _findOperation(id);

    if (operation['display_status'] == 'cancelled') {
      throw StateError('This operation has been cancelled.');
    }

    if (operation['display_status'] == 'completed') {
      throw StateError('This operation has already completed.');
    }

    if (operation['is_signed_up'] == true) {
      throw StateError('You have already joined this operation.');
    }

    if (operation['is_full'] == true) {
      throw StateError('This operation is already full.');
    }

    if (!safetyAcknowledged) {
      throw StateError('Please acknowledge the safety reminder.');
    }

    final currentVersion =
        operation['safety_reminder_version']?.toString() ?? '1.0';
    if (reminderVersion != null &&
        reminderVersion.isNotEmpty &&
        reminderVersion != currentVersion) {
      throw StateError(
        'The safety reminder was updated. Please review the latest reminder and try again.',
      );
    }

    operation['signed_up_count'] = (operation['signed_up_count'] as int) + 1;
    operation['remaining_slots'] =
        (operation['volunteer_slots'] as int) -
            (operation['signed_up_count'] as int);
    operation['is_full'] = operation['remaining_slots'] == 0;
    operation['is_signed_up'] = true;

    return Map<String, dynamic>.from(operation);
  }

  @override
  Future<Map<String, dynamic>> cancel(int id) async {
    final operation = _findOperation(id);

    if (operation['display_status'] == 'cancelled') {
      throw StateError('Cannot cancel sign-up while operation is cancelled.');
    }

    if (operation['is_signed_up'] != true) {
      throw StateError('You have not joined this operation.');
    }

    operation['signed_up_count'] = (operation['signed_up_count'] as int) - 1;
    operation['remaining_slots'] =
        (operation['volunteer_slots'] as int) -
            (operation['signed_up_count'] as int);
    operation['is_full'] = false;
    operation['is_signed_up'] = false;

    return Map<String, dynamic>.from(operation);
  }

  @override
  Future<List<Map<String, dynamic>>> myOperations() async {
    return _operations
        .where(
          (operation) =>
              operation['is_signed_up'] == true &&
              (operation['display_status'] == 'scheduled' ||
                  operation['display_status'] == 'ongoing'),
        )
        .map((operation) => Map<String, dynamic>.from(operation))
        .toList();
  }

  Map<String, dynamic> _findOperation(int id) {
    return _operations.firstWhere(
      (operation) => operation['id'] == id,
      orElse: () => throw StateError('Operation not found.'),
    );
  }
}
