import 'dart:async';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import '../utils/constants.dart';

class BleService {
  final FlutterReactiveBle _ble = FlutterReactiveBle();
  StreamSubscription<DiscoveredDevice>? _scanSubscription;
  StreamSubscription<ConnectionStateUpdate>? _connectionSubscription;
  StreamSubscription<List<int>>? _characteristicSubscription;
  
  String? _connectedDeviceId;
  final _heartRateController = StreamController<int>.broadcast();
  
  Stream<int> get heartRateStream => _heartRateController.stream;
  bool get isConnected => _connectedDeviceId != null;

  Future<void> scanAndConnect() async {
    try {
      // Scan for devices
      _scanSubscription = _ble.scanForDevices(
        withServices: [],
        scanMode: ScanMode.lowLatency,
        requireLocationServicesEnabled: false,
      ).listen(
        (device) {
          // Check if device name contains "COOSPO" or "H808S" or is a heart rate monitor
          if (device.name.toLowerCase().contains('coospo') ||
              device.name.toLowerCase().contains('h808s') ||
              device.name.toLowerCase().contains('heart') ||
              device.name.isEmpty) {
            _connectToDevice(device.id);
          }
        },
        onError: (error) {
          _heartRateController.addError(error);
        },
      );
    } catch (e) {
      _heartRateController.addError(e);
    }
  }

  Future<void> _connectToDevice(String deviceId) async {
    try {
      _scanSubscription?.cancel();
      
      _connectionSubscription = _ble.connectToDevice(
        id: deviceId,
        connectionTimeout: const Duration(seconds: 10),
      ).listen(
        (connectionState) {
          if (connectionState.connectionState == DeviceConnectionState.connected) {
            _connectedDeviceId = deviceId;
            _subscribeToHeartRate(deviceId);
          } else if (connectionState.connectionState == DeviceConnectionState.disconnected) {
            _connectedDeviceId = null;
          }
        },
        onError: (error) {
          _heartRateController.addError(error);
        },
      );
    } catch (e) {
      _heartRateController.addError(e);
    }
  }

  Future<void> _subscribeToHeartRate(String deviceId) async {
    try {
      final characteristic = QualifiedCharacteristic(
        serviceId: Uuid.parse(Constants.heartRateServiceUuid),
        characteristicId: Uuid.parse(Constants.heartRateMeasurementCharacteristicUuid),
        deviceId: deviceId,
      );

      _characteristicSubscription = _ble.subscribeToCharacteristic(characteristic).listen(
        (data) {
          if (data.isNotEmpty) {
            // Heart rate format: first byte is flags, second byte is heart rate value
            // If bit 0 of flags is 0, heart rate is 8-bit (1 byte), otherwise 16-bit (2 bytes)
            final flags = data[0];
            int heartRate;
            
            if ((flags & 0x01) == 0) {
              // 8-bit heart rate
              heartRate = data[1];
            } else {
              // 16-bit heart rate (little-endian)
              heartRate = data[1] | (data[2] << 8);
            }
            
            _heartRateController.add(heartRate);
          }
        },
        onError: (error) {
          _heartRateController.addError(error);
        },
      );
    } catch (e) {
      _heartRateController.addError(e);
    }
  }

  Future<void> disconnect() async {
    await _scanSubscription?.cancel();
    await _connectionSubscription?.cancel();
    await _characteristicSubscription?.cancel();
    
    // Cancelling the connection subscription will disconnect the device
    _connectedDeviceId = null;
  }

  void dispose() {
    disconnect();
    _heartRateController.close();
  }
}

