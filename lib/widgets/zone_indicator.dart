import 'package:flutter/material.dart';
import '../utils/zone_calculator.dart';

class ZoneIndicator extends StatelessWidget {
  final int zone;
  final ZoneCalculator zoneCalculator;

  const ZoneIndicator({
    super.key,
    required this.zone,
    required this.zoneCalculator,
  });

  Color _getZoneColor(int zone) {
    switch (zone) {
      case 1:
        return Colors.blue;
      case 2:
        return Colors.green;
      case 3:
        return Colors.yellow;
      case 4:
        return Colors.orange;
      case 5:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: _getZoneColor(zone).withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getZoneColor(zone),
          width: 2,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Zone $zone',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: _getZoneColor(zone),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            zoneCalculator.getZoneName(zone),
            style: TextStyle(
              fontSize: 16,
              color: _getZoneColor(zone),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${zoneCalculator.getZoneMinHeartRate(zone)} - ${zoneCalculator.getZoneMaxHeartRate(zone)} bpm',
            style: const TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}

