import 'package:flutter/material.dart';
import '../services/api_service.dart';

class PortScannerScreen extends StatefulWidget {
  const PortScannerScreen({Key? key}) : super(key: key);

  @override
  _PortScannerScreenState createState() => _PortScannerScreenState();
}

class _PortScannerScreenState extends State<PortScannerScreen> {
  final ipController = TextEditingController();
  final rangeController = TextEditingController();
  List<int> openPorts = [];
  bool isScanning = false;
  int? currentPort;

  // Map of common port numbers to their services
  final Map<int, String> portServices = {
    20: "FTP Data",
    21: "FTP Control",
    22: "SSH",
    23: "Telnet",
    25: "SMTP",
    53: "DNS",
    80: "HTTP",
    110: "POP3",
    143: "IMAP",
    443: "HTTPS",
    465: "SMTPS",
    587: "SMTP (Submission)",
    993: "IMAPS",
    995: "POP3S",
    3306: "MySQL",
    3389: "RDP",
    8080: "HTTP Alternate",
  };

  Future<void> scanPorts() async {
    setState(() {
      isScanning = true;
      openPorts.clear();
      currentPort = null;
    });

    String ip = ipController.text.trim();
    String range = rangeController.text.trim();

    var parts = range.split("-");
    int startPort = int.parse(parts[0]);
    int endPort = int.parse(parts[1]);

    for (int port = startPort; port <= endPort; port++) {
      setState(() {
        currentPort = port;
      });

      try {
        var result = await ApiService.scanPorts(ip, "$port-$port");
        if (result['open_ports'] != null && result['open_ports'].isNotEmpty) {
          setState(() {
            openPorts.addAll(List<int>.from(result['open_ports']));
          });
        }
      } catch (e) {
        debugPrint("Error scanning port $port: $e");
      }
    }

    setState(() {
      isScanning = false;
      currentPort = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Port Scanner")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: ipController,
              decoration: const InputDecoration(labelText: "Target IP"),
            ),
            TextField(
              controller: rangeController,
              decoration: const InputDecoration(
                labelText: "Port Range (e.g., 20-25)",
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: isScanning ? null : scanPorts,
              child: Text(isScanning ? "Scanning..." : "Start Scan"),
            ),
            const SizedBox(height: 16),
            if (isScanning && currentPort != null)
              Column(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 8),
                  Text("Scanning port: $currentPort"),
                ],
              ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: openPorts.length,
                itemBuilder: (context, index) {
                  final port = openPorts[index];
                  final service = portServices[port] ?? "Unknown Service";
                  return ListTile(
                    leading: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                    title: Text("Port $port is open"),
                    subtitle: Text(service),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
