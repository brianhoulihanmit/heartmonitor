import 'constants.dart';

class ZoneCalculator {
  final int userAge;
  late final int maxHeartRate;

  ZoneCalculator({int? age}) : userAge = age ?? Constants.defaultAge {
    maxHeartRate = Constants.calculateMaxHeartRate(userAge);
  }

  int calculateZone(int heartRate) {
    final percentage = heartRate / maxHeartRate;

    if (percentage >= Constants.zone5Min && percentage <= Constants.zone5Max) {
      return 5;
    } else if (percentage >= Constants.zone4Min && percentage < Constants.zone4Max) {
      return 4;
    } else if (percentage >= Constants.zone3Min && percentage < Constants.zone3Max) {
      return 3;
    } else if (percentage >= Constants.zone2Min && percentage < Constants.zone2Max) {
      return 2;
    } else if (percentage >= Constants.zone1Min && percentage < Constants.zone1Max) {
      return 1;
    } else if (percentage < Constants.zone1Min) {
      return 1; // Below zone 1, default to zone 1
    } else {
      return 5; // Above zone 5, default to zone 5
    }
  }

  String getZoneName(int zone) {
    switch (zone) {
      case 1:
        return 'Recovery';
      case 2:
        return 'Aerobic';
      case 3:
        return 'Aerobic Endurance';
      case 4:
        return 'Anaerobic';
      case 5:
        return 'Maximum Effort';
      default:
        return 'Unknown';
    }
  }

  int getZoneMinHeartRate(int zone) {
    switch (zone) {
      case 1:
        return (maxHeartRate * Constants.zone1Min).round();
      case 2:
        return (maxHeartRate * Constants.zone2Min).round();
      case 3:
        return (maxHeartRate * Constants.zone3Min).round();
      case 4:
        return (maxHeartRate * Constants.zone4Min).round();
      case 5:
        return (maxHeartRate * Constants.zone5Min).round();
      default:
        return 0;
    }
  }

  int getZoneMaxHeartRate(int zone) {
    switch (zone) {
      case 1:
        return (maxHeartRate * Constants.zone1Max).round();
      case 2:
        return (maxHeartRate * Constants.zone2Max).round();
      case 3:
        return (maxHeartRate * Constants.zone3Max).round();
      case 4:
        return (maxHeartRate * Constants.zone4Max).round();
      case 5:
        return maxHeartRate;
      default:
        return 0;
    }
  }
}

