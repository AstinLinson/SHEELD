import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/ble_manager.dart';
import '../theme/app_theme.dart';
import '../widgets/ring_gauge.dart';
import '../widgets/sparkline.dart';

/// What the dashboard is currently telling the wearer, derived from
/// BLE connection state + the latest sensor packet (if any).
enum _Mode { offline, waiting, calibrating, alert, safe }

const _historyLength = 24;

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
  final _ble = BleManager.instance;

  SensorPacket? _latest;
  BleState _bleState = BleState.idle;
  DateTime? _lastUpdate;

  final List<double> _rfHistory = [];
  final List<double> _tempHistory = [];

  StreamSubscription? _packetSub;
  StreamSubscription? _stateSub;
  Timer? _tickTimer;

  late final AnimationController _sweepCtrl;

  @override
  void initState() {
    super.initState();
    _sweepCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2300))..repeat();

    _packetSub = _ble.packets.listen(_onPacket);
    _stateSub = _ble.states.listen((s) => setState(() => _bleState = s));
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });

    _requestPermissionsAndScan();
  }

  Future<void> _requestPermissionsAndScan() async {
    await [Permission.bluetoothScan, Permission.bluetoothConnect, Permission.location].request();
    _ble.startScan();
  }

  void _onPacket(SensorPacket p) {
    setState(() {
      _latest = p;
      _lastUpdate = DateTime.now();
      _pushHistory(_rfHistory, p.rf.toDouble());
      _pushHistory(_tempHistory, p.temperature);
    });
  }

  void _pushHistory(List<double> history, double value) {
    history.add(value);
    if (history.length > _historyLength) history.removeAt(0);
  }

  @override
  void dispose() {
    _packetSub?.cancel();
    _stateSub?.cancel();
    _tickTimer?.cancel();
    _sweepCtrl.dispose();
    super.dispose();
  }

  _Mode get _mode {
    if (_bleState != BleState.connected) return _Mode.offline;
    final p = _latest;
    if (p == null) return _Mode.waiting;
    if (p.scan == 'baseline') return _Mode.calibrating;
    if (p.isAlert) return _Mode.alert;
    return _Mode.safe;
  }

  String get _lastUpdateText {
    if (_lastUpdate == null) return 'Never';
    final diff = DateTime.now().difference(_lastUpdate!).inSeconds;
    if (diff < 2) return 'Just now';
    return '${diff}s ago';
  }

  String get _connectionText {
    switch (_bleState) {
      case BleState.idle:
        return 'Idle';
      case BleState.scanning:
        return 'Scanning…';
      case BleState.connecting:
        return 'Connecting…';
      case BleState.connected:
        return 'Connected';
      case BleState.disconnected:
        return 'Disconnected — retrying…';
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = _mode;
    final confidence = (_latest?.confidence ?? 0.0).clamp(0.0, 1.0);

    final ringColor = switch (mode) {
      _Mode.safe || _Mode.waiting => AppColors.pinkLight,
      _Mode.calibrating => AppColors.pink,
      _Mode.alert => AppColors.pinkDeep,
      _Mode.offline => AppColors.offline,
    };
    final heroIcon = switch (mode) {
      _Mode.offline => Icons.bluetooth_disabled_rounded,
      _Mode.waiting => Icons.hourglass_top_rounded,
      _Mode.calibrating => Icons.track_changes_rounded,
      _Mode.alert => Icons.warning_rounded,
      _Mode.safe => Icons.verified_rounded,
    };
    final headline = switch (mode) {
      _Mode.offline => 'Device Offline',
      _Mode.waiting => 'Waiting for Sensor Data',
      _Mode.calibrating => 'Learning This Room',
      _Mode.alert => 'Anomaly Detected',
      _Mode.safe => 'No Threats Detected',
    };
    final subtext = switch (mode) {
      _Mode.offline => 'Lost connection to the SHEELD device. Reconnect to resume monitoring.',
      _Mode.waiting => 'Connected — waiting for the first sensor packet.',
      _Mode.calibrating => 'Hold the device steady while SHEELD records a baseline for this room.',
      _Mode.alert => 'RF signal deviates sharply from baseline — scan the immediate area.',
      _Mode.safe => 'Readings match the recorded baseline for this room.',
    };
    final chipText = switch (mode) {
      _Mode.offline => 'SIGNAL LOST',
      _Mode.waiting => null,
      _Mode.calibrating => 'RECORDING…',
      _Mode.alert || _Mode.safe => '${(confidence * 100).round()}% CONFIDENCE',
    };
    final chipSolid = mode == _Mode.alert;

    final scanText = switch (mode) {
      _Mode.offline => 'SCAN PAUSED',
      _Mode.waiting => 'AWAITING DATA',
      _Mode.calibrating => 'BASELINE SCAN',
      _Mode.alert || _Mode.safe => 'ACTIVE SCAN',
    };
    final scanSolid = mode == _Mode.alert;
    final scanBg = mode == _Mode.offline ? AppColors.offlineTile : (scanSolid ? AppColors.pinkDeep : AppColors.pinkPale);
    final scanFg = mode == _Mode.offline ? AppColors.offline : (scanSolid ? Colors.white : AppColors.pinkDeep);

    final showReconnect = _bleState == BleState.disconnected || _bleState == BleState.idle;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: Column(
        children: [
          _Header(connectionText: _connectionText, connected: _bleState == BleState.connected),
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: -22,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                    ),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(18, 20, 18, MediaQuery.of(context).padding.bottom + 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('DETECTION STATUS', style: AppText.label()),
                              _Pill(text: scanText, bg: scanBg, fg: scanFg),
                            ],
                          ),
                          const SizedBox(height: 4),
                          _Hero(
                            mode: mode,
                            icon: heroIcon,
                            ringColor: ringColor,
                            progress: confidence,
                            headline: headline,
                            subtext: subtext,
                            chipText: chipText,
                            chipSolid: chipSolid,
                            sweepCtrl: _sweepCtrl,
                            onReconnect: showReconnect ? _requestPermissionsAndScan : null,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _SensorTile(
                                  filled: true,
                                  icon: Icons.sensors_rounded,
                                  label: 'RF Signal',
                                  value: _latest != null ? '${_latest!.rf}' : '—',
                                  unit: 'ADC units',
                                  history: _rfHistory,
                                  sparkColor: mode == _Mode.alert ? AppColors.pinkDeep : AppColors.pink,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _SensorTile(
                                  filled: false,
                                  icon: Icons.device_thermostat_rounded,
                                  label: 'Thermal',
                                  value: _latest != null ? _latest!.temperature.toStringAsFixed(1) : '—',
                                  unit: '°C · live',
                                  history: _tempHistory,
                                  sparkColor: AppColors.pink,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Container(
                            decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
                            padding: const EdgeInsets.only(top: 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(shape: BoxShape.circle, color: ringColor),
                                ),
                                const SizedBox(width: 10),
                                Text(_connectionText, style: AppText.body(size: 11.5, weight: FontWeight.w600, color: AppColors.ink)),
                                const Spacer(),
                                Text('Last packet', style: AppText.label(size: 9, spacing: 1)),
                                const SizedBox(width: 6),
                                Text(_lastUpdateText, style: AppText.mono(size: 10.5, color: AppColors.inkFaint)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String connectionText;
  final bool connected;

  const _Header({required this.connectionText, required this.connected});

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(20, topPad + 10, 20, 34),
      decoration: const BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.white.withOpacity(0.35), blurRadius: 0, spreadRadius: 3)],
            ),
            child: const Icon(Icons.shield_rounded, color: AppColors.pinkDeep, size: 21),
          ),
          const SizedBox(width: 11),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SHEELD', style: AppText.display(size: 18, weight: FontWeight.w700, color: Colors.white)),
              Text(
                'HIDDEN DEVICE SCANNER',
                style: AppText.label(size: 8.5, color: Colors.white.withOpacity(0.78)),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(999)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: connected ? 1 : 0.35,
                  child: Container(width: 7, height: 7, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white)),
                ),
                const SizedBox(width: 6),
                Text(connectionText, style: AppText.label(size: 10, spacing: 0.4, color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final _Mode mode;
  final IconData icon;
  final Color ringColor;
  final double progress;
  final String headline;
  final String subtext;
  final String? chipText;
  final bool chipSolid;
  final AnimationController sweepCtrl;
  final VoidCallback? onReconnect;

  const _Hero({
    required this.mode,
    required this.icon,
    required this.ringColor,
    required this.progress,
    required this.headline,
    required this.subtext,
    required this.chipText,
    required this.chipSolid,
    required this.sweepCtrl,
    required this.onReconnect,
  });

  @override
  Widget build(BuildContext context) {
    final indeterminate = mode == _Mode.calibrating || mode == _Mode.waiting;
    final showSweep = mode == _Mode.calibrating;

    return Column(
      children: [
        SizedBox(
          width: 126,
          height: 126,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (showSweep)
                AnimatedBuilder(
                  animation: sweepCtrl,
                  builder: (context, _) => Transform.rotate(
                    angle: sweepCtrl.value * 2 * math.pi,
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SweepGradient(
                          colors: [Colors.transparent, AppColors.pink.withOpacity(0.6), Colors.transparent],
                          stops: const [0.0, 0.12, 0.32],
                        ),
                      ),
                    ),
                  ),
                ),
              RingGauge(
                progress: progress,
                indeterminate: indeterminate,
                color: ringColor,
                trackColor: AppColors.lineStrong,
                center: Icon(icon, size: 42, color: ringColor),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(headline, textAlign: TextAlign.center, style: AppText.display()),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Text(subtext, textAlign: TextAlign.center, style: AppText.body()),
        ),
        if (chipText != null) ...[
          const SizedBox(height: 14),
          _Pill(
            text: chipText!,
            bg: chipSolid ? AppColors.pinkDeep : Colors.transparent,
            fg: chipSolid ? Colors.white : AppColors.inkSoft,
            outline: !chipSolid,
            mono: true,
          ),
        ],
        if (onReconnect != null) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onReconnect,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: Text('Reconnect to SHEELD', style: AppText.body(size: 12.5, weight: FontWeight.w700, color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.pink,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SensorTile extends StatelessWidget {
  final bool filled;
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final List<double> history;
  final Color sparkColor;

  const _SensorTile({
    required this.filled,
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.history,
    required this.sparkColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: filled ? AppColors.pinkPale : AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: filled ? null : Border.all(color: AppColors.pinkPale, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(color: AppColors.pinkPale, borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, size: 13, color: AppColors.pinkDeep),
              ),
              const SizedBox(width: 6),
              Expanded(child: Text(label, style: AppText.label(size: 9.5, spacing: 1))),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: AppText.mono(size: 21)),
              const SizedBox(width: 4),
            ],
          ),
          Text(unit, style: AppText.body(size: 10, color: AppColors.inkFaint)),
          const SizedBox(height: 8),
          Sparkline(values: history, color: sparkColor, height: 24),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  final bool outline;
  final bool mono;

  const _Pill({required this.text, required this.bg, required this.fg, this.outline = false, this.mono = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: outline ? Border.all(color: AppColors.lineStrong, width: 1.4) : null,
      ),
      child: Text(
        text,
        style: mono ? AppText.mono(size: 11, color: fg) : AppText.label(size: 9.5, spacing: 0.8, color: fg),
      ),
    );
  }
}
