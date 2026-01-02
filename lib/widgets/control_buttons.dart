import 'package:flutter/material.dart';

class ControlButtons extends StatelessWidget {
  final bool isWorkoutActive;
  final bool isFatigueTrackingActive;
  final VoidCallback onStartStopWorkout;
  final VoidCallback onStartStopFatigueZone;
  final VoidCallback onRetrainModel;
  final VoidCallback onCheckStatus;
  final VoidCallback onGetLatestModel;

  const ControlButtons({
    super.key,
    required this.isWorkoutActive,
    required this.isFatigueTrackingActive,
    required this.onStartStopWorkout,
    required this.onStartStopFatigueZone,
    required this.onRetrainModel,
    required this.onCheckStatus,
    required this.onGetLatestModel,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: onStartStopWorkout,
                icon: Icon(isWorkoutActive ? Icons.stop : Icons.play_arrow),
                label: Text(isWorkoutActive ? 'Stop Workout' : 'Start Workout'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: onStartStopFatigueZone,
                icon: Icon(isFatigueTrackingActive ? Icons.pause : Icons.track_changes),
                label: Text(isFatigueTrackingActive ? 'Stop Fatigue Zone' : 'Start Fatigue Zone'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onRetrainModel,
                icon: const Icon(Icons.refresh),
                label: const Text('Retrain Model'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onCheckStatus,
                icon: const Icon(Icons.info_outline),
                label: const Text('Check Status'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onGetLatestModel,
            icon: const Icon(Icons.download),
            label: const Text('Get Latest Model'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }
}

