import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/field_reports_repository.dart';
import '../../data/zones_repository.dart';
import '../../theme/app_colors.dart';
import 'field_reports_screen.dart';

class CommunityMapScreen extends StatefulWidget {
  final FieldReportsRepository? repository;
  final ZonesRepository? zonesRepository;

  const CommunityMapScreen({
    super.key,
    this.repository,
    this.zonesRepository,
  });

  @override
  State<CommunityMapScreen> createState() => _CommunityMapScreenState();
}

class _CommunityMapScreenState extends State<CommunityMapScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _santolanCenter = LatLng(14.6143, 121.0897);

  late final FieldReportsRepository _repository;
  late final ZonesRepository _zonesRepository;

  List<Map<String, dynamic>> _pins = [];
  Map<String, dynamic>? _selectedPin;
  bool _isLoading = true;
  String _layerFilter = 'all'; // all, operations, reports, evacuation

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? FieldReportsRepository();
    _zonesRepository = widget.zonesRepository ?? ZonesRepository();
    _loadMapData();
  }

  Future<void> _loadMapData() async {
    setState(() => _isLoading = true);
    try {
      final mapData = await _repository.fetchCommunityMap();
      final parsed = _normalizePins(mapData);
      if (parsed.isNotEmpty) {
        if (!mounted) return;
        setState(() {
          _pins = parsed;
          _isLoading = false;
        });
        return;
      }
    } catch (_) {
      // Fallback to static Santolan zones below
    }

    final zones = await _zonesRepository.fetchZones();
    if (!mounted) return;
    setState(() {
      _pins = zones
          .map(
            (z) => {
              'code': z.code,
              'name': z.name,
              'latitude': z.latitude,
              'longitude': z.longitude,
              'active_operations_count': 0,
              'urgent_reports_count': 0,
              'evacuation_centers_count': 0,
              'operations': const [],
              'field_reports': const [],
              'evacuation_centers': const [],
            },
          )
          .toList();
      _isLoading = false;
    });
  }

  List<Map<String, dynamic>> _normalizePins(Map<String, dynamic> mapData) {
    final rawZones = mapData['zones'] ?? mapData['pins'] ?? mapData['items'];
    if (rawZones is! List) return const [];

    return rawZones.whereType<Map>().map((raw) {
      final m = Map<String, dynamic>.from(raw);
      final ops = m['operations'] is List ? m['operations'] as List : const [];
      final reports = m['field_reports'] is List
          ? m['field_reports'] as List
          : (m['reports'] is List ? m['reports'] as List : const []);
      final centers = m['evacuation_centers'] is List
          ? m['evacuation_centers'] as List
          : const [];

      final code = (m['code'] ?? m['zone_code'] ?? m['id'])?.toString() ?? '';
      var name =
          (m['name'] ?? m['zone_name'] ?? m['title'] ?? m['label'])
              ?.toString()
              .trim() ??
          '';
      if (name.isEmpty && code.isNotEmpty) {
        for (final z in ZonesRepository.fallbackZones) {
          if (z.code == code) {
            name = z.name;
            break;
          }
        }
        if (name.isEmpty) {
          name = code.replaceAll('_', ' ');
        }
      }

      return {
        ...m,
        'code': code,
        'name': name.isEmpty ? 'Santolan Zone' : name,
        'latitude':
            ((m['latitude'] ?? m['lat']) as num?)?.toDouble() ?? 14.6143,
        'longitude':
            ((m['longitude'] ?? m['lng']) as num?)?.toDouble() ?? 121.0897,
        'active_operations_count':
            ((m['active_operations_count'] ?? m['operations_count']) as num?)
                    ?.toInt() ??
                ops.length,
        'urgent_reports_count':
            ((m['urgent_reports_count'] ??
                        m['field_reports_count'] ??
                        m['reports_count']) as num?)
                    ?.toInt() ??
                reports.length,
        'evacuation_centers_count':
            ((m['evacuation_centers_count'] ?? m['centers_count']) as num?)
                    ?.toInt() ??
                centers.length,
        'operations': ops,
        'field_reports': reports,
        'evacuation_centers': centers,
      };
    }).toList();
  }

  List<Map<String, dynamic>> get _filteredPins {
    if (_layerFilter == 'all') return _pins;
    return _pins.where((pin) {
      final ops = (pin['active_operations_count'] as num?)?.toInt() ?? 0;
      final reports = (pin['urgent_reports_count'] as num?)?.toInt() ?? 0;
      final centers = (pin['evacuation_centers_count'] as num?)?.toInt() ?? 0;
      return switch (_layerFilter) {
        'operations' => ops > 0,
        'reports' => reports > 0,
        'evacuation' => centers > 0,
        _ => true,
      };
    }).toList();
  }

  ({Color bg, IconData icon, int badge}) _pinVisual(Map<String, dynamic> pin) {
    final ops = (pin['active_operations_count'] as num?)?.toInt() ?? 0;
    final reports = (pin['urgent_reports_count'] as num?)?.toInt() ?? 0;
    final centers = (pin['evacuation_centers_count'] as num?)?.toInt() ?? 0;

    if (reports > 0 && (_layerFilter == 'reports' || _layerFilter == 'all')) {
      return (
        bg: const Color(0xFFEA580C),
        icon: Icons.report_problem_rounded,
        badge: reports,
      );
    }
    if (ops > 0 && (_layerFilter == 'operations' || _layerFilter == 'all')) {
      return (
        bg: _primaryBlue,
        icon: Icons.volunteer_activism_rounded,
        badge: ops,
      );
    }
    if (centers > 0) {
      return (
        bg: const Color(0xFF16A34A),
        icon: Icons.shield_rounded,
        badge: centers,
      );
    }
    return (
      bg: const Color(0xFF64748B),
      icon: Icons.location_on_rounded,
      badge: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final visiblePins = _filteredPins;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.darkHeading,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Community › Live Map',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Santolan Community Map',
                              style: TextStyle(
                                color: AppColors.darkHeading,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh map',
                        icon: Icon(
                          Icons.refresh_rounded,
                          color: AppColors.darkHeading,
                        ),
                        onPressed: _loadMapData,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(left: 8),
                    child: Row(
                      children: [
                        _buildLayerChip('all', 'All Zones'),
                        const SizedBox(width: 8),
                        _buildLayerChip('operations', 'Active Ops'),
                        const SizedBox(width: 8),
                        _buildLayerChip('reports', 'Hazard Reports'),
                        const SizedBox(width: 8),
                        _buildLayerChip('evacuation', 'Evacuation Sites'),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Map area
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: _santolanCenter,
                      initialZoom: 15.0,
                      minZoom: 13.0,
                      maxZoom: 18.0,
                      onTap: (_, _) => setState(() => _selectedPin = null),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.esagip.santolan.mobile',
                      ),
                      MarkerLayer(
                        markers: visiblePins.map((pin) {
                          final lat =
                              (pin['latitude'] as num?)?.toDouble() ?? 14.6143;
                          final lng = (pin['longitude'] as num?)?.toDouble() ??
                              121.0897;
                          final visual = _pinVisual(pin);
                          final isSelected = _selectedPin != null &&
                              _selectedPin!['code'] == pin['code'];

                          return Marker(
                            point: LatLng(lat, lng),
                            width: isSelected ? 52 : 44,
                            height: isSelected ? 52 : 44,
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedPin = pin),
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    width: isSelected ? 44 : 36,
                                    height: isSelected ? 44 : 36,
                                    decoration: BoxDecoration(
                                      color: visual.bg,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: isSelected ? 3 : 2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.25),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      visual.icon,
                                      color: Colors.white,
                                      size: isSelected ? 21 : 18,
                                    ),
                                  ),
                                  if (visual.badge > 0)
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0F172A),
                                          borderRadius:
                                              BorderRadius.circular(99),
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Text(
                                          '${visual.badge}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),

                  if (_isLoading)
                    const Positioned(
                      top: 12,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Card(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Loading Santolan pins...',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Privacy / static-pin notice
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.privacy_tip_outlined,
                            size: 13,
                            color: AppColors.softBlueFg,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Static zone pins · No GPS tracking',
                            style: TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Selected zone card
                  if (_selectedPin != null)
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 14,
                      child: _buildZoneDetailCard(_selectedPin!),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLayerChip(String value, String label) {
    final selected = _layerFilter == value;
    return GestureDetector(
      onTap: () => setState(() {
        _layerFilter = value;
        _selectedPin = null;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? _primaryBlue : AppColors.elevatedSurface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected ? _primaryBlue : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.primaryText,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildZoneDetailCard(Map<String, dynamic> pin) {
    final name = pin['name']?.toString() ?? 'Santolan Zone';
    final opsCount = (pin['active_operations_count'] as num?)?.toInt() ?? 0;
    final reportsCount = (pin['urgent_reports_count'] as num?)?.toInt() ?? 0;
    final centersCount =
        (pin['evacuation_centers_count'] as num?)?.toInt() ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    color: AppColors.darkHeading,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.secondaryText,
                ),
                onPressed: () => setState(() => _selectedPin = null),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _statPill(
                '$opsCount Active Ops',
                AppColors.softBlueBg,
                AppColors.softBlueFg,
              ),
              const SizedBox(width: 6),
              _statPill(
                '$reportsCount Reports',
                AppColors.softOrangeBg,
                AppColors.softOrangeText,
              ),
              const SizedBox(width: 6),
              _statPill(
                '$centersCount Evac',
                AppColors.softGreenBg,
                AppColors.softGreenText,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const FieldReportsScreen(),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: _primaryBlue,
                side: BorderSide(color: AppColors.softBlueBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.report_problem_outlined, size: 16),
              label: const Text(
                'View / Submit Rehab Reports',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statPill(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
