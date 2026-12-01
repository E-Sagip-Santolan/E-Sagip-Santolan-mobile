import 'community_repository.dart';

class MockCommunityRepository implements CommunityRepository {
  List<Map<String, dynamic>> _seedItems() {
    final now = DateTime.now();
    return [
      {
        'id': 1,
        'type': 'emergency_alert',
        'title': 'Orange Rainfall Warning — Marikina River Level Rising',
        'body':
            'Prepare go-bags and monitor Barangay Santolan BDRRMC advisories. Residents near low-lying riverbanks should stay alert for possible pre-emptive evacuation.',
        'status': 'published',
        'published_at':
            now.subtract(const Duration(minutes: 2)).toIso8601String(),
        'created_at':
            now.subtract(const Duration(minutes: 5)).toIso8601String(),
      },
      {
        'id': 2,
        'type': 'announcement',
        'title': 'Relief packs available at Santolan Covered Court',
        'body':
            'Affected families may coordinate with their zone leaders or proceed to the Santolan Covered Court near Barangay Hall for relief pack distribution.',
        'status': 'published',
        'published_at':
            now.subtract(const Duration(hours: 3)).toIso8601String(),
        'created_at': now.subtract(const Duration(hours: 4)).toIso8601String(),
      },
      {
        'id': 3,
        'type': 'advisory',
        'title': 'Updated flood monitoring zones along F. Mariano Ave.',
        'body':
            'BDRRMC flood markers along F. Mariano Ave. and Zone 1–3 creeks have been recalibrated. Avoid parking along designated rescue lanes during heavy rain.',
        'status': 'published',
        'published_at':
            now.subtract(const Duration(days: 1, hours: 2)).toIso8601String(),
        'created_at':
            now.subtract(const Duration(days: 1, hours: 3)).toIso8601String(),
      },
      {
        'id': 4,
        'type': 'announcement',
        'title': 'Weekend BDRRMC First Aid & Go-Bag Orientation',
        'body':
            'Open to all Barangay Santolan residents and registered volunteers this Saturday, 9:00 AM at the Barangay Multipurpose Hall.',
        'status': 'published',
        'published_at':
            now.subtract(const Duration(days: 2)).toIso8601String(),
        'created_at': now.subtract(const Duration(days: 2)).toIso8601String(),
      },
    ];
  }

  final List<Map<String, dynamic>> _centers = [
    {
      'id': 1,
      'name': 'Santolan Elementary School',
      'address': 'F. Mariano Ave., Zone 1, Santolan',
      'notes':
          'Medical desk, drinking water, generator & PWD ramp available.',
      'status': 'open',
      'capacity_summary': 'Capacity: 350 evacuees · 120 occupied',
      'phone_number': '(02) 8645-1102',
      'updated_at': '2026-12-01T08:00:00+08:00',
    },
    {
      'id': 2,
      'name': 'Santolan Covered Court',
      'address': 'Near Barangay Hall, Zone 2, Santolan',
      'notes': 'Relief packing & family staging area. Pet-friendly corner.',
      'status': 'open',
      'capacity_summary': 'Capacity: 220 evacuees · 65 occupied',
      'phone_number': '0917 123 4587',
      'updated_at': '2026-12-01T08:00:00+08:00',
    },
    {
      'id': 3,
      'name': 'Barangay Multipurpose Hall',
      'address': 'Santolan Proper, Zone 3, Pasig City',
      'notes':
          'Reserved for seniors, pregnant women & medical priority families.',
      'status': 'standby',
      'capacity_summary': 'Capacity: 150 evacuees · Priority Care',
      'phone_number': '(02) 8645-1098',
      'updated_at': '2026-12-01T08:00:00+08:00',
    },
  ];

  final List<Map<String, dynamic>> _contacts = [
    {
      'id': 1,
      'name': 'Santolan BDRRMC Hotline',
      'phone_number': '(02) 8645-1098',
      'category': 'BDRRMC',
      'hours': '24/7 Immediate Response',
      'is_primary': true,
      'updated_at': '2026-12-01T08:00:00+08:00',
    },
    {
      'id': 2,
      'name': 'Barangay Santolan Operations',
      'phone_number': '0917 123 4587',
      'category': 'BDRRMC',
      'hours': '24/7 Disaster Response Desk',
      'updated_at': '2026-12-01T08:00:00+08:00',
    },
    {
      'id': 3,
      'name': 'Pasig City DRRMO (C3)',
      'phone_number': '(02) 8643-0000',
      'category': 'CITY RESCUE',
      'hours': '24/7 Citywide Emergency',
      'updated_at': '2026-12-01T08:00:00+08:00',
    },
    {
      'id': 4,
      'name': 'Santolan Health Center',
      'phone_number': '(02) 8645-2214',
      'category': 'MEDICAL',
      'hours': 'Mon–Sat · 7:00 AM–5:00 PM',
      'updated_at': '2026-12-01T08:00:00+08:00',
    },
    {
      'id': 5,
      'name': 'BFP Pasig Fire Station',
      'phone_number': '(02) 8641-2815',
      'category': 'FIRE',
      'hours': '24/7 Fire & Rescue',
      'updated_at': '2026-12-01T08:00:00+08:00',
    },
    {
      'id': 6,
      'name': 'PNP Santolan Sub-Station 7',
      'phone_number': '0998 598 7842',
      'category': 'POLICE',
      'hours': '24/7 Peace & Order',
      'updated_at': '2026-12-01T08:00:00+08:00',
    },
  ];

  final List<Map<String, dynamic>> _tips = [
    {
      'id': 1,
      'badge': 'BEFORE · GO-BAG',
      'phase': 'Before',
      'hazard': 'Go-Bag',
      'title': 'Pack a 72-Hour Family Emergency Go-Bag',
      'body':
          'Store drinking water (3L/person), ready-to-eat food, flashlight, power bank, maintenance meds, and waterproof ID copies.',
      'checklist': [
        'Check battery & expiry dates every 3 months',
        'Keep near the main exit door',
      ],
      'source': 'Santolan BDRRMC',
      'updated_at': '2026-12-01T08:00:00+08:00',
    },
    {
      'id': 2,
      'badge': 'DURING · FLOOD',
      'phase': 'During',
      'hazard': 'Flood',
      'title': 'Move Early When River Warning Turns Orange',
      'body':
          'Switch off main electrical breakers before water enters the ground floor. Proceed to Santolan Elementary School or Covered Court.',
      'checklist': [
        'Never walk or drive through moving floodwater',
        'Wear closed-toe shoes during evacuation',
      ],
      'source': 'Santolan BDRRMC / PAGASA',
      'updated_at': '2026-12-01T08:00:00+08:00',
    },
    {
      'id': 3,
      'badge': 'DURING · EARTHQUAKE',
      'phase': 'During',
      'hazard': 'Earthquake',
      'title': 'Drop, Cover, and Hold On',
      'body':
          'Stay away from glass windows and shelves. Wait for shaking to stop before moving calmly to an open evacuation area.',
      'checklist': [
        'Protect head and neck under sturdy furniture',
        'Expect aftershocks and check for gas leaks',
      ],
      'source': 'PHIVOLCS / Santolan BDRRMC',
      'updated_at': '2026-12-01T08:00:00+08:00',
    },
    {
      'id': 4,
      'badge': 'AFTER · RECOVERY',
      'phase': 'After',
      'hazard': 'Recovery',
      'title': 'Inspect Utilities & Disinfect Safely',
      'body':
          'Have an electrician check wet outlets before restoring power. Boil drinking water until health advisories clear.',
      'checklist': [
        'Document flood damage photos before cleanup',
        'Report hazards to Barangay Santolan BDRRMC',
      ],
      'source': 'Santolan BDRRMC / DOH',
      'updated_at': '2026-12-01T08:00:00+08:00',
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> items({String? type}) async {
    await Future.delayed(const Duration(milliseconds: 220));
    final all = _seedItems();
    if (type != null && type.trim().isNotEmpty) {
      return all
          .where((item) => item['type'] == type.trim())
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return all.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> evacuationCenters() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _centers.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> emergencyContacts() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _contacts.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> tips() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _tips.map((e) => Map<String, dynamic>.from(e)).toList();
  }
}
