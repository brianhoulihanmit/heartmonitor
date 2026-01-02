import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';
import '../models/heart_rate_data.dart';
import '../utils/constants.dart';

class StorageService {
  Future<Directory> get _workoutDataDirectory async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${appDir.path}/${Constants.workoutDataDirectory}');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> get _modelDirectory async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${appDir.path}/${Constants.modelDirectory}');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> saveHeartRateData(HeartRateData data) async {
    final dir = await _workoutDataDirectory;
    final file = File('${dir.path}/${data.workoutId}.csv');
    
    // Append to CSV file
    final exists = await file.exists();
    if (!exists) {
      // Write header
      await file.writeAsString('timestamp,heart_rate,zone,fatigue_probability,workout_id\n');
    }
    
    // Append data row
    await file.writeAsString('${data.toCsvRow()}\n', mode: FileMode.append);
  }

  Future<List<HeartRateData>> loadWorkoutData(String workoutId) async {
    final dir = await _workoutDataDirectory;
    final file = File('${dir.path}/$workoutId.csv');
    
    if (!await file.exists()) {
      return [];
    }
    
    final content = await file.readAsString();
    final rows = const CsvToListConverter().convert(content);
    
    // Skip header row
    return rows.skip(1).map((row) {
      return HeartRateData(
        timestamp: DateTime.parse(row[0] as String),
        heartRate: row[1] as int,
        zone: row[2] as int,
        fatigueProbability: row[3] as double,
        workoutId: row[4] as String,
      );
    }).toList();
  }

  Future<String> getWorkoutCsvPath(String workoutId) async {
    final dir = await _workoutDataDirectory;
    return '${dir.path}/$workoutId.csv';
  }

  Future<List<String>> getAllWorkoutIds() async {
    final dir = await _workoutDataDirectory;
    if (!await dir.exists()) {
      return [];
    }
    
    final files = dir.listSync();
    return files
        .whereType<File>()
        .where((file) => file.path.endsWith('.csv'))
        .map((file) => file.path.split('/').last.replaceAll('.csv', ''))
        .toList();
  }

  Future<void> saveModel(File modelFile, String version) async {
    final dir = await _modelDirectory;
    final targetFile = File('${dir.path}/model_$version.tflite');
    await modelFile.copy(targetFile.path);
  }

  Future<File?> getModelFile(String version) async {
    final dir = await _modelDirectory;
    final file = File('${dir.path}/model_$version.tflite');
    if (await file.exists()) {
      return file;
    }
    return null;
  }

  Future<String?> getLatestModelVersion() async {
    final dir = await _modelDirectory;
    if (!await dir.exists()) {
      return null;
    }
    
    final files = dir.listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.tflite'))
        .toList();
    
    if (files.isEmpty) {
      return null;
    }
    
    // Sort by modification time, get latest
    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    final latestFile = files.first;
    final fileName = latestFile.path.split('/').last;
    // Extract version from filename: model_version.tflite
    return fileName.replaceAll('model_', '').replaceAll('.tflite', '');
  }

  Future<Directory> getModelDirectory() async {
    return await _modelDirectory;
  }
}

