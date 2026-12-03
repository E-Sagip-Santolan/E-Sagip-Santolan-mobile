import 'guide_repository.dart';

class MockGuideRepository implements GuideRepository {
  @override
  Future<Map<String, dynamic>> ask(String question) async {
    await Future.delayed(const Duration(milliseconds: 450));

    final normalized = question.trim().toLowerCase();

    if (normalized.contains('flood')) {
      return {
        'answer':
            '1. Move immediately to higher ground and switch off main electrical breakers before water enters the ground floor.\n'
            '2. Never walk or drive through moving floodwater.\n'
            '3. Bring your 72-hour go-bag and proceed to Santolan Elementary School or Santolan Covered Court.',
        'urgent': false,
        'source': 'gemini',
        'sources': [
          'Move Early When River Warning Turns Orange',
          'Pack a 72-Hour Family Emergency Go-Bag',
        ],
        'contacts': <Map<String, dynamic>>[],
      };
    }

    if (normalized.contains('sunog')) {
      return {
        'answer':
            'EMERGENCY — SUNOG: Lumabas agad ng bahay, huwag nang balikan ang mga gamit, at tumawag agad sa BFP Pasig o 911 mula sa ligtas na lugar. Lumayo sa usok at manatiling mababa kung makapal ang usok.',
        'urgent': true,
        'source': 'keyword',
        'sources': [
          'Fire Safety & Immediate Evacuation Guide',
        ],
        'contacts': [
          {
            'name': 'National Emergency Hotline',
            'phone_number': '911',
            'category': 'EMERGENCY',
          },
          {
            'name': 'BFP Pasig Fire Station',
            'phone_number': '(02) 8641-2815',
            'category': 'FIRE',
          },
          {
            'name': 'Santolan BDRRMC Hotline',
            'phone_number': '(02) 8645-1098',
            'category': 'BDRRMC',
          },
        ],
      };
    }

    return {
      'answer':
          'I could not find a direct match in the Barangay Santolan guide for that question. Please contact Barangay Santolan BDRRMC directly for verified assistance, or ask about floods, earthquakes, fire safety, evacuation centers, or using the E-Sagip app.',
      'urgent': false,
      'source': 'fallback',
      'sources': <String>[],
      'contacts': [
        {
          'name': 'Santolan BDRRMC Hotline',
          'phone_number': '(02) 8645-1098',
          'category': 'BDRRMC',
        },
        {
          'name': 'Barangay Santolan Operations',
          'phone_number': '0917 123 4587',
          'category': 'BDRRMC',
        },
      ],
    };
  }
}
