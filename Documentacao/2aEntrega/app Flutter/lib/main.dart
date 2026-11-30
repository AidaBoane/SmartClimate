import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const SmartClimateApp());
}

class SmartClimateApp extends StatelessWidget {
  const SmartClimateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartClimate',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const DashboardPage(),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final TextEditingController _ipController =
      TextEditingController(text: '192.168.1.100');

  Timer? _timer;
  bool _loading = false;
  bool _connected = false;
  String? _errorMessage;

  double? _temperature;
  double? _humidity;
  double? _dewPoint;
  bool _relayOn = false;
  String _mode = 'AUTO';
  double _humOn = 65.0;
  double _humOff = 60.0;

  String get _baseUrl {
    final raw = _ipController.text.trim();
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    return 'http://$raw';
  }

  @override
  void initState() {
    super.initState();
    _fetchStatus();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      _fetchStatus(silent: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ipController.dispose();
    super.dispose();
  }

  Future<void> _fetchStatus({bool silent = false}) async {
    if (!silent) {
      setState(() => _loading = true);
    }

    try {
      final uri = Uri.parse('$_baseUrl/status');
      final response = await http.get(uri).timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        setState(() {
          _connected = true;
          _errorMessage = null;
          _temperature = (data['temperature'] as num?)?.toDouble();
          _humidity = (data['humidity'] as num?)?.toDouble();
          _dewPoint = (data['dew_point'] as num?)?.toDouble();
          _relayOn = data['relay'] == true;
          _mode = (data['mode'] ?? 'AUTO').toString();
          _humOn = (data['hum_on'] as num?)?.toDouble() ?? _humOn;
          _humOff = (data['hum_off'] as num?)?.toDouble() ?? _humOff;
        });
      } else {
        setState(() {
          _connected = false;
          _errorMessage = 'HTTP ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _connected = false;
        _errorMessage = 'Sem resposta do ESP32';
      });
    } finally {
      if (!silent && mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _sendControl({
    String? mode,
    double? humOn,
    double? humOff,
  }) async {
    final params = <String, String>{};
    if (mode != null) params['mode'] = mode;
    if (humOn != null) params['hum_on'] = humOn.toStringAsFixed(1);
    if (humOff != null) params['hum_off'] = humOff.toStringAsFixed(1);

    try {
      final uri = Uri.parse('$_baseUrl/control').replace(queryParameters: params);
      final response = await http.get(uri).timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        setState(() {
          _connected = true;
          _errorMessage = null;
          _relayOn = data['relay'] == true;
          _mode = (data['mode'] ?? _mode).toString();
          _humOn = (data['hum_on'] as num?)?.toDouble() ?? _humOn;
          _humOff = (data['hum_off'] as num?)?.toDouble() ?? _humOff;
        });
      }
    } catch (_) {
      setState(() {
        _errorMessage = 'Falha ao enviar comando';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SmartClimate'),
        actions: [
          IconButton(
            onPressed: () => _fetchStatus(),
            icon: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _connected ? Icons.wifi : Icons.wifi_off,
                        color: _connected ? Colors.green : Colors.red,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _connected ? 'Ligado ao ESP32' : 'Desligado',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _ipController,
                          decoration: const InputDecoration(
                            labelText: 'IP do ESP32 (ver no OLED)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () => _fetchStatus(),
                        child: const Text('Ligar'),
                      ),
                    ],
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  label: 'Temperatura',
                  value: _temperature != null
                      ? '${_temperature!.toStringAsFixed(1)} °C'
                      : '--',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  label: 'Humidade',
                  value: _humidity != null
                      ? '${_humidity!.toStringAsFixed(1)} %'
                      : '--',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  label: 'Ponto de Orvalho',
                  value: _dewPoint != null
                      ? '${_dewPoint!.toStringAsFixed(1)} °C'
                      : '--',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  label: 'Ventoinhas (Relé)',
                  value: _relayOn ? 'LIGADAS' : 'DESLIGADAS',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Modo de Controlo',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'AUTO', label: Text('AUTO')),
                      ButtonSegment(value: 'ON', label: Text('FORÇAR ON')),
                      ButtonSegment(value: 'OFF', label: Text('FORÇAR OFF')),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (selection) {
                      final selected = selection.first;
                      setState(() => _mode = selected);
                      _sendControl(mode: selected);
                    },
                  ),
                  const SizedBox(height: 16),
                  Text('Limiar Ligar Humidade: ${_humOn.toStringAsFixed(1)} %'),
                  Slider(
                    value: _humOn.clamp(30.0, 90.0),
                    min: 30.0,
                    max: 90.0,
                    divisions: 60,
                    label: '${_humOn.toStringAsFixed(1)} %',
                    onChanged: (val) => setState(() => _humOn = val),
                    onChangeEnd: (val) {
                      final safeOff = val - 3.0;
                      setState(() => _humOff = safeOff);
                      _sendControl(humOn: val, humOff: safeOff);
                    },
                  ),
                  Text('Limiar Desligar (Histerese): ${_humOff.toStringAsFixed(1)} %'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;

  const _MetricCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}