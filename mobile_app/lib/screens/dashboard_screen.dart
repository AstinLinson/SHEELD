import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/ble_manager.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  final _ble = BleManager.instance;

  SensorPacket? _latest;
  BleState      _bleState = BleState.idle;
  DateTime?     _lastUpdate;

  StreamSubscription? _packetSub;
  StreamSubscription? _stateSub;

  // Alert pulse animation
  late AnimationController _pulseCtrl;
  late Animation<double>   _pulseAnim;

  // Confidence bar animation
  late AnimationController _barCtrl;
  late Animation<double>   _barAnim;

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _barCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _barAnim = Tween(begin: 0.0, end: 0.0).animate(
      CurvedAnimation(parent: _barCtrl, curve: Curves.easeOut),
    );

    _packetSub = _ble.packets.listen(_onPacket);
    _stateSub  = _ble.states.listen(_onState);

    _requestPermissionsAndScan();
  }

  Future<void> _requestPermissionsAndScan() async {
    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();
    _ble.startScan();
  }

  void _onPacket(SensorPacket p) {
    setState(() {
      _latest    = p;
      _lastUpdate = DateTime.now();
      // Animate confidence bar to new value
      _barAnim = Tween(begin: _barAnim.value, end: p.confidence)
          .animate(CurvedAnimation(parent: _barCtrl, curve: Curves.easeOut));
      _barCtrl.forward(from: 0);
    });
  }

  void _onState(BleState s) {
    setState(() => _bleState = s);
  }

  @override
  void dispose() {
    _packetSub?.cancel();
    _stateSub?.cancel();
    _pulseCtrl.dispose();
    _barCtrl.dispose();
    super.dispose();
  }

  String get _lastUpdateText {
    if (_lastUpdate == null) return 'Never';
    final diff = DateTime.now().difference(_lastUpdate!).inSeconds;
    if (diff < 2) return 'Just now';
    return '${diff}s ago';
  }

  String get _bleStateText {
    switch (_bleState) {
      case BleState.idle:         return 'Idle';
      case BleState.scanning:     return 'Scanning...';
      case BleState.connecting:   return 'Connecting...';
      case BleState.connected:    return 'Connected';
      case BleState.disconnected: return 'Disconnected – Retrying...';
    }
  }

  Color get _bleStateColor {
    switch (_bleState) {
      case BleState.connected:    return const Color(0xFF22c55e);
      case BleState.disconnected: return const Color(0xFFef4444);
      case BleState.scanning:
      case BleState.connecting:   return const Color(0xFFf59e0b);
      default:                    return const Color(0xFF64748b);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAlert    = _latest?.isAlert ?? false;
    final confidence = _latest?.confidence ?? 0.0;
    final pct        = (confidence * 100).toInt();

    const bgColor      = Color(0xFF0a0c12);
    const cardColor    = Color(0xFF181c2a);
    const borderColor  = Color(0x12ffffff);
    final safeColor    = const Color(0xFF22c55e);
    final alertColor   = const Color(0xFFef4444);
    final statusColor  = isAlert ? alertColor : safeColor;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ---- HEADER ----
            SliverAppBar(
              backgroundColor: const Color(0xFF12151f),
              pinned: true,
              elevation: 0,
              title: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/logo.png',
                      width: 34,
                      height: 34,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        // Fallback text if logo.png is missing
                        return Container(
                          width: 34, height: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFF4f6ef7),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [BoxShadow(color: const Color(0x5f4f6ef7), blurRadius: 16)],
                          ),
                          child: const Center(
                            child: Text('S', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'SHEELD',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'HIDDEN CAMERA DETECTOR',
                    style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 9, letterSpacing: 1),
                  ),
                ],
              ),
            ),

            // ---- BODY ----
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([

                  // ---- STATUS CARD ----
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: statusColor.withOpacity(0.25),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: statusColor.withOpacity(isAlert ? 0.25 : 0.1),
                          blurRadius: isAlert ? 40 : 20,
                          spreadRadius: isAlert ? 4 : 0,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        // Status indicator
                        Text(
                          'DETECTION STATUS',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.35),
                            fontSize: 10,
                            letterSpacing: 3,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Badge
                        if (isAlert)
                          FadeTransition(
                            opacity: _pulseAnim,
                            child: _statusBadge('⚠ ALERT', alertColor),
                          )
                        else
                          _statusBadge('● SAFE', safeColor),

                        const SizedBox(height: 28),

                        // Confidence
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'CONFIDENCE',
                              style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 10, letterSpacing: 2),
                            ),
                            AnimatedBuilder(
                              animation: _barAnim,
                              builder: (_, __) => Text(
                                '${(_barAnim.value * 100).toInt()}%',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Bar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: Container(
                            height: 8,
                            color: Colors.white.withOpacity(0.07),
                            child: AnimatedBuilder(
                              animation: _barAnim,
                              builder: (_, __) => FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: _barAnim.value.clamp(0.0, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: _barAnim.value > 0.6
                                          ? [const Color(0xFFf59e0b), alertColor]
                                          : [safeColor, const Color(0xFF4f6ef7)],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ---- RF + TEMP GRID ----
                  Row(
                    children: [
                      Expanded(child: _sensorCard('📡', 'RF SIGNAL', '${_latest?.rf ?? '---'}', 'ADC units')),
                      const SizedBox(width: 12),
                      Expanded(child: _sensorCard('🌡', 'TEMPERATURE', _latest != null ? '${_latest!.temperature.toStringAsFixed(1)}' : '---', '°C')),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // ---- BLE STATUS CARD ----
                  Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    child: Row(
                      children: [
                        // Dot
                        Container(
                          width: 10, height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _bleStateColor,
                            boxShadow: [BoxShadow(color: _bleStateColor.withOpacity(0.5), blurRadius: 8)],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('BLE Status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                            Text(_bleStateText, style: TextStyle(color: _bleStateColor, fontSize: 12)),
                          ],
                        ),
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('LAST UPDATE', style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 9, letterSpacing: 1)),
                            StatefulBuilder(
                              builder: (_, set) {
                                // Refresh every second for "Xs ago" timer
                                Future.delayed(const Duration(seconds: 1), () { if (mounted) set(() {}); });
                                return Text(
                                  _lastUpdateText,
                                  style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ---- SCAN STATE ----
                  if (_latest != null)
                    Container(
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      child: Row(
                        children: [
                          Text('SCAN MODE', style: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 10, letterSpacing: 2)),
                          const Spacer(),
                          Text(
                            (_latest!.scan).toUpperCase(),
                            style: TextStyle(
                              color: _latest!.scan == 'active' ? safeColor : const Color(0xFFf59e0b),
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 28),

                  // Reconnect button (shown only when disconnected)
                  if (_bleState == BleState.disconnected || _bleState == BleState.idle)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4f6ef7),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: _requestPermissionsAndScan,
                        child: const Text('SCAN FOR SHEELD', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 2)),
                      ),
                    ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(String text, Color color) {
    return Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: 44,
        fontWeight: FontWeight.w900,
        letterSpacing: 4,
        shadows: [Shadow(color: color.withOpacity(0.5), blurRadius: 30)],
      ),
    );
  }

  Widget _sensorCard(String icon, String label, String value, String unit) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF181c2a),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x12ffffff)),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 10, letterSpacing: 1)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
          Text(unit, style: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 11)),
        ],
      ),
    );
  }
}
