import 'package:flutter/material.dart';
import '../services/api_service.dart';

class TracerouteScreen extends StatefulWidget {
  const TracerouteScreen({super.key});

  @override
  State<TracerouteScreen> createState() => _TracerouteScreenState();
}

class _TracerouteScreenState extends State<TracerouteScreen> {
  final TextEditingController _hostController = TextEditingController();
  bool _isLoading = false;
  List<Map<String, dynamic>> _hops = [];
  String _error = "";

  Future<void> _runTraceroute() async {
    final host = _hostController.text.trim();
    if (host.isEmpty) {
      setState(() => _error = "Please enter a host or IP.");
      return;
    }

    setState(() {
      _isLoading = true;
      _error = "";
      _hops = [];
    });

    try {
      final hops = await ApiService.tracerouteHost(host: host);
      if (hops is List) {
        setState(() {
          _hops = hops
              .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
              .toList();
        });
      } else {
        setState(() => _error = "Unexpected API response");
      }
    } catch (e) {
      setState(() => _error = "Traceroute failed: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildHopCard(Map<String, dynamic> hop) {
    final hopNum = hop['hop'] != null ? hop['hop'].toString() : "-";
    final ip = hop['ip']?.toString() ?? "-";

    // RTTs
    String rtts = "-";
    if (hop['rtts'] != null && (hop['rtts'] as List).isNotEmpty) {
      rtts = (hop['rtts'] as List).map((r) => r.toString()).join(", ");
    }

    final raw = hop['raw']?.toString() ?? "";

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Expanded(
                  flex: 1,
                  child: Text(
                    "Hop",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    "IP",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    "RTTs (ms)",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ],
            ),
            const Divider(height: 8, thickness: 1),
            Row(
              children: [
                Expanded(flex: 1, child: Text(hopNum)),
                Expanded(flex: 3, child: Text(ip)),
                Expanded(flex: 4, child: Text(rtts)),
              ],
            ),
            if (raw.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(
                  "Raw: $raw",
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Traceroute Utility")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _hostController,
              decoration: const InputDecoration(
                labelText: "Enter host or IP",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isLoading ? null : _runTraceroute,
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Run Traceroute"),
            ),
            const SizedBox(height: 16),
            if (_error.isNotEmpty)
              Text(
                _error,
                style: const TextStyle(color: Colors.red, fontSize: 16),
              )
            else if (_hops.isEmpty)
              const Expanded(
                child: Center(child: Text("No traceroute data yet")),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: _hops.length,
                  itemBuilder: (context, index) => _buildHopCard(_hops[index]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
