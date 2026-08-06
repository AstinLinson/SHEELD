import 'dart:async';
import 'dart:convert';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

// Nordic UART Service UUIDs — must match firmware
const String _NUS_SERVICE    = "6e400001-b5a3-f393-e0a9-e50e24dcca9e";
const String _NUS_TX_CHAR    = "6e400003-b5a3-f393-e0a9-e50e24dcca9e";
const String _DEVICE_NAME    = "SHEELD_Device";
const Duration _scanTimeout  = Duration(seconds: 10);
const Duration _reconnectDelay = Duration(seconds: 3);

/// Model representing one parsed sensor packet from the ESP32
class SensorPacket {
  final String status;
  final double confidence;
  final int rf;
  final double temperature;
  final String scan;
  final DateTime receivedAt;

  SensorPacket({
    required this.status,
    required this.confidence,
    required this.rf,
    required this.temperature,
    required this.scan,
  }) : receivedAt = DateTime.now();

  bool get isAlert => status == "ALERT";

  factory SensorPacket.fromJson(Map<String, dynamic> json) {
    return SensorPacket(
      status:      (json['status']      as String? ?? 'SAFE').toUpperCase(),
      confidence:  (json['confidence']  as num?    ?? 0.0).toDouble(),
      rf:          (json['rf']          as num?    ?? 0).toInt(),
      temperature: (json['temperature'] as num?    ?? 0.0).toDouble(),
      scan:        (json['scan']        as String? ?? 'unknown'),
    );
  }
}

/// BLE connection state exposed to the UI
enum BleState { idle, scanning, connecting, connected, disconnected }

/// Central BLE manager — scan, connect, subscribe, auto-reconnect
class BleManager {
  BleManager._();
  static final BleManager instance = BleManager._();

  final StreamController<SensorPacket> _packetController =
      StreamController<SensorPacket>.broadcast();

  final StreamController<BleState> _stateController =
      StreamController<BleState>.broadcast();

  Stream<SensorPacket> get packets => _packetController.stream;
  Stream<BleState>     get states  => _stateController.stream;

  BluetoothDevice?       _device;
  StreamSubscription?    _charSubscription;
  StreamSubscription?    _connectionSubscription;
  bool                   _intentionalDisconnect = false;
  String                 _rxBuffer = "";  // accumulate partial BLE chunks

  BleState _currentState = BleState.idle;
  BleState get currentState => _currentState;

  void _emitState(BleState state) {
    _currentState = state;
    _stateController.add(state);
  }

  /// Start scanning for SHEELD_Device and connect automatically
  Future<void> startScan() async {
    if (_currentState == BleState.scanning || _currentState == BleState.connecting) return;

    _intentionalDisconnect = false;
    _emitState(BleState.scanning);

    // Stop any ongoing scan first
    await FlutterBluePlus.stopScan();

    // Listen for scan results
    StreamSubscription? scanSub;
    scanSub = FlutterBluePlus.scanResults.listen((results) async {
      for (final r in results) {
        if (r.device.platformName == _DEVICE_NAME || 
            r.advertisementData.advName == _DEVICE_NAME) {
          await FlutterBluePlus.stopScan();
          await scanSub?.cancel();
          await _connect(r.device);
          return;
        }
      }
    });

    FlutterBluePlus.startScan(timeout: _scanTimeout);

    // Handle scan timeout
    await Future.delayed(_scanTimeout + const Duration(milliseconds: 500));
    if (_currentState == BleState.scanning) {
      await scanSub.cancel();
      _emitState(BleState.disconnected);
    }
  }

  Future<void> _connect(BluetoothDevice device) async {
    _emitState(BleState.connecting);
    _device = device;

    try {
      await device.connect(autoConnect: false, timeout: const Duration(seconds: 8));
      _emitState(BleState.connected);
      _setupConnectionMonitor(device);
      await _subscribeToNotifications(device);
    } catch (e) {
      _emitState(BleState.disconnected);
      _scheduleReconnect();
    }
  }

  void _setupConnectionMonitor(BluetoothDevice device) {
    _connectionSubscription?.cancel();
    _connectionSubscription = device.connectionState.listen((state) {
      if (state == BluetoothConnectionState.disconnected && !_intentionalDisconnect) {
        _emitState(BleState.disconnected);
        _charSubscription?.cancel();
        _scheduleReconnect();
      }
    });
  }

  Future<void> _subscribeToNotifications(BluetoothDevice device) async {
    final services = await device.discoverServices();

    for (final service in services) {
      if (service.uuid.toString().toLowerCase() == _NUS_SERVICE) {
        for (final char in service.characteristics) {
          if (char.uuid.toString().toLowerCase() == _NUS_TX_CHAR) {
            await char.setNotifyValue(true);
            _charSubscription?.cancel();
            _charSubscription = char.onValueReceived.listen(_onDataReceived);
            return;
          }
        }
      }
    }
  }

  void _onDataReceived(List<int> data) {
    // Accumulate chunks (BLE may split large packets)
    _rxBuffer += utf8.decode(data, allowMalformed: true);

    // Process complete lines (JSON ends with \n in firmware)
    while (_rxBuffer.contains('\n')) {
      final idx  = _rxBuffer.indexOf('\n');
      final line = _rxBuffer.substring(0, idx).trim();
      _rxBuffer  = _rxBuffer.substring(idx + 1);

      if (line.isEmpty) continue;
      try {
        final json = jsonDecode(line) as Map<String, dynamic>;
        if (json['device'] == 'SHEELD') {
          _packetController.add(SensorPacket.fromJson(json));
        }
      } catch (_) {
        // Ignore malformed/partial packets
      }
    }
  }

  void _scheduleReconnect() {
    if (_intentionalDisconnect) return;
    Future.delayed(_reconnectDelay, () {
      if (!_intentionalDisconnect) startScan();
    });
  }

  Future<void> disconnect() async {
    _intentionalDisconnect = true;
    await _charSubscription?.cancel();
    await _connectionSubscription?.cancel();
    await _device?.disconnect();
    _emitState(BleState.idle);
  }

  void dispose() {
    _packetController.close();
    _stateController.close();
  }
}
