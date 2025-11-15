// // ping_screen.dart
// import 'package:flutter/material.dart';
// import '../services/api_service.dart';

// class PingScreen extends StatefulWidget {
//   const PingScreen({Key? key}) : super(key: key);

//   @override
//   State<PingScreen> createState() => _PingScreenState();
// }

// class _PingScreenState extends State<PingScreen> {
//   final TextEditingController _controller = TextEditingController();
//   String _result = "";
//   bool _isLoading = false;

//   Future<void> _pingTarget() async {
//     final target = _controller.text.trim();
//     if (target.isEmpty) {
//       setState(() => _result = "Please enter a domain or IP.");
//       return;
//     }

//     setState(() {
//       _isLoading = true;
//       _result = "";
//     });

//     try {
//       final data = await ApiService.pingHost(host: target, count: 10);

//       setState(() {
//         _result =
//             "Host: ${data['host']}\nStatus: ${data['success'] ? "Online" : "Offline"}\n"
//             "Transmitted: ${data['transmitted']}\nReceived: ${data['received']}\n"
//             "Loss: ${data['loss_percent'] ?? "N/A"}%\n"
//             "RTT (ms):\n \t min=${data['min_rtt_ms'] ?? "N/A"},\n \t avg=${data['avg_rtt_ms'] ?? "N/A"},\n \t max=${data['max_rtt_ms'] ?? "N/A"}";
//       });
//     } catch (e) {
//       setState(() {
//         _result = "Error: $e";
//       });
//     } finally {
//       setState(() => _isLoading = false);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("Ping Utility")),
//       body: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.stretch,
//           children: [
//             TextField(
//               controller: _controller,
//               decoration: const InputDecoration(
//                 labelText: "Enter domain or IP",
//                 border: OutlineInputBorder(),
//               ),
//             ),
//             const SizedBox(height: 16),
//             ElevatedButton(
//               onPressed: _isLoading ? null : _pingTarget,
//               child: _isLoading
//                   ? const CircularProgressIndicator(color: Colors.white)
//                   : const Text("Ping"),
//             ),
//             const SizedBox(height: 24),
//             SelectableText(_result, style: const TextStyle(fontSize: 16)),
//           ],
//         ),
//       ),
//     );
//   }
// }

// screens/ping_screen.dart
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class PingScreen extends StatefulWidget {
  const PingScreen({Key? key}) : super(key: key);

  @override
  State<PingScreen> createState() => _PingScreenState();
}

class _PingScreenState extends State<PingScreen> {
  final TextEditingController _hostController = TextEditingController(
    text: "google.com",
  );
  final TextEditingController _countController = TextEditingController(
    text: "10",
  );
  bool _isLoading = false;
  String _error = "";
  Map<String, dynamic>? _lastResult;

  Future<void> _ping() async {
    final host = _hostController.text.trim();
    final count = int.tryParse(_countController.text.trim()) ?? 10;
    if (host.isEmpty) {
      setState(() => _error = "Please enter a host or IP.");
      return;
    }

    setState(() {
      _isLoading = true;
      _error = "";
      _lastResult = null;
    });

    try {
      final res = await ApiService.pingHost(
        host: host,
        count: count,
        timeout: 2,
        fallbackTcp: true,
        tcpPort: 80,
      );

      setState(() {
        _lastResult = res;
      });
    } catch (e) {
      setState(() {
        _error = "Ping failed: $e";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _buildResultCard() {
    if (_lastResult == null) {
      return const SizedBox.shrink();
    }

    final r = _lastResult!;
    final icmpSuccess = r['success'] == true;
    final tcp = r['tcp_fallback'] as Map<String, dynamic>?;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Host: ${r['host'] ?? 'unknown'}",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (icmpSuccess) ...[
              const Text("ICMP Ping: Success "),
              const SizedBox(height: 6),
              Text("Transmitted: ${r['transmitted'] ?? '-'}"),
              Text("Received: ${r['received'] ?? '-'}"),
              Text("Loss: ${r['loss_percent'] ?? '-'}%"),
              Text(
                "RTT (ms) — min: ${r['min_rtt_ms'] ?? '-'}, avg: ${r['avg_rtt_ms'] ?? '-'}, max: ${r['max_rtt_ms'] ?? '-'}",
              ),
            ] else ...[
              const Text("ICMP Ping: Failed "),
            ],
            const SizedBox(height: 8),
            if (tcp != null) ...[
              const Divider(),
              Text(
                "TCP Fallback (port ${tcp['port'] ?? 'N/A'}):",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (tcp['success'] == true) ...[
                Text("Connected "),
                Text("Time: ${tcp['connect_time_ms'] ?? '-'} ms"),
                Text(
                  "RTT (ms) — min: ${tcp['connect_time_ms'] ?? '-'}, avg: ${tcp['connect_time_ms'] ?? '-'}, max: ${tcp['connect_time_ms'] ?? '-'}",
                ),
              ] else ...[
                Text("TCP failed  — ${tcp['error'] ?? 'no details'}"),
              ],
            ],
            if (r['raw'] != null && (r['raw'] as String).isNotEmpty) ...[
              const Divider(),
              const Text(
                "Raw output:",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SelectableText(r['raw'] as String),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _hostController.dispose();
    _countController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Ping Utility")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _hostController,
              decoration: const InputDecoration(
                labelText: "Host or IP",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _countController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Count",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _isLoading ? null : _ping,
                  child: _isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text("Ping"),
                ),
              ],
            ),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(_error, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                child: Column(children: [_buildResultCard()]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
