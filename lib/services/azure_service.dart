import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';
import '../models/model_version.dart';

class AzureService {
  final String baseUrl;
  String? functionKey;

  AzureService({String? customBaseUrl, this.functionKey})
      : baseUrl = customBaseUrl ?? Constants.baseUrl;

  Future<String?> getUploadUrl(String workoutId) async {
    try {
      final url = Uri.parse('$baseUrl${Constants.getUploadUrlEndpoint}');
      final response = await http.get(
        url.replace(queryParameters: {
          'workoutId': workoutId,
          if (functionKey != null) 'code': functionKey!,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['uploadUrl'] as String?;
      }
      return null;
    } catch (e) {
      print('Error getting upload URL: $e');
      return null;
    }
  }

  Future<bool> uploadCsvToBlob(String csvFilePath, String uploadUrl) async {
    try {
      final file = File(csvFilePath);
      if (!await file.exists()) {
        return false;
      }

      final csvContent = await file.readAsBytes();
      final response = await http.put(
        Uri.parse(uploadUrl),
        headers: {'x-ms-blob-type': 'BlockBlob'},
        body: csvContent,
      );

      return response.statusCode == 201;
    } catch (e) {
      print('Error uploading CSV to blob: $e');
      return false;
    }
  }

  Future<bool> notifyUpload(String workoutId) async {
    try {
      final url = Uri.parse('$baseUrl${Constants.notifyUploadEndpoint}');
      final response = await http.post(
        url.replace(queryParameters: {
          if (functionKey != null) 'code': functionKey!,
        }),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'workoutId': workoutId}),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error notifying upload: $e');
      return false;
    }
  }

  Future<String?> retrainModel() async {
    try {
      final url = Uri.parse('$baseUrl${Constants.retrainModelEndpoint}');
      final response = await http.post(
        url.replace(queryParameters: {
          if (functionKey != null) 'code': functionKey!,
        }),
      );

      if (response.statusCode == 202) {
        final data = json.decode(response.body);
        return data['runId'] as String?;
      }
      return null;
    } catch (e) {
      print('Error triggering retrain: $e');
      return null;
    }
  }

  Future<TrainingStatus?> checkStatus(String runId) async {
    try {
      final url = Uri.parse('$baseUrl${Constants.checkStatusEndpoint}/$runId');
      final response = await http.get(
        url.replace(queryParameters: {
          if (functionKey != null) 'code': functionKey!,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final status = data['status'] as String;
        switch (status.toLowerCase()) {
          case 'queued':
            return TrainingStatus.queued;
          case 'running':
            return TrainingStatus.running;
          case 'succeeded':
            return TrainingStatus.succeeded;
          case 'failed':
            return TrainingStatus.failed;
          default:
            return null;
        }
      }
      return null;
    } catch (e) {
      print('Error checking status: $e');
      return null;
    }
  }

  Future<ModelVersion?> getLatestModel() async {
    try {
      final url = Uri.parse('$baseUrl${Constants.getLatestModelEndpoint}');
      final response = await http.get(
        url.replace(queryParameters: {
          if (functionKey != null) 'code': functionKey!,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return ModelVersion.fromJson(data);
      }
      return null;
    } catch (e) {
      print('Error getting latest model: $e');
      return null;
    }
  }

  Future<bool> downloadModel(String downloadUrl, String savePath) async {
    try {
      final response = await http.get(Uri.parse(downloadUrl));
      if (response.statusCode == 200) {
        final file = File(savePath);
        await file.writeAsBytes(response.bodyBytes);
        return true;
      }
      return false;
    } catch (e) {
      print('Error downloading model: $e');
      return false;
    }
  }
}

