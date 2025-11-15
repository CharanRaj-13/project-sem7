// // network_scanner_screen.dart
// import 'package:flutter/material.dart';
// import 'package:network_info_plus/network_info_plus.dart'; // Add this package
// import '../services/api_service.dart';
// import 'dart:io';

// class NetworkScannerScreen extends StatefulWidget {
//   const NetworkScannerScreen({super.key});

//   @override
//   State<NetworkScannerScreen> createState() => _NetworkScannerScreenState();
// }

// class _NetworkScannerScreenState extends State<NetworkScannerScreen> {
//   bool _isLoading = false;
//   List<Map<String, dynamic>> _devices = [];
//   String _error = "";

//   @override
//   void initState() {
//     super.initState();
//     _scanNetwork();
//   }

//   Future<String> _getSubnet() async {
//     try {
//       final info = NetworkInfo();
//       String? wifiIP = await info.getWifiIP();
//       if (wifiIP != null) {
//         // Assuming /24 subnet mask for home Wi-Fi
//         final parts = wifiIP.split('.');
//         if (parts.length == 4) {
//           return "${parts[0]}.${parts[1]}.${parts[2]}.0/24";
//         }
//       }
//     } catch (e) {
//       print("Error getting subnet: $e");
//     }
//     // Fallback
//     return "192.168.0.1/24";
//   }

//   Future<void> _scanNetwork() async {
//     setState(() {
//       _isLoading = true;
//       _error = "";
//       _devices = [];
//     });

//     try {
//       String subnet = await _getSubnet();
//       List<Map<String, dynamic>> devices = await ApiService.networkScan(subnet);

//       setState(() {
//         _devices = devices;
//       });
//     } catch (e) {
//       setState(() {
//         _error = e.toString();
//       });
//     } finally {
//       setState(() {
//         _isLoading = false;
//       });
//     }
//   }

//   Widget _buildDeviceCard(Map<String, dynamic> device) {
//     return Card(
//       margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
//       elevation: 3,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       child: ListTile(
//         leading: const Icon(Icons.devices, color: Colors.blue),
//         title: Text(device['ip'] ?? "Unknown IP"),
//         subtitle: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text("MAC: ${device['mac'] ?? "N/A"}"),
//             Text("Vendor: ${device['vendor'] ?? "N/A"}"),
//           ],
//         ),
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Network Scanner"),
//         actions: [
//           IconButton(icon: const Icon(Icons.refresh), onPressed: _scanNetwork),
//         ],
//       ),
//       body: _isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : _error.isNotEmpty
//           ? Center(child: Text("Error: $_error"))
//           : _devices.isEmpty
//           ? const Center(child: Text("No devices found"))
//           : ListView.builder(
//               itemCount: _devices.length,
//               itemBuilder: (context, index) =>
//                   _buildDeviceCard(_devices[index]),
//             ),
//     );
//   }
// }

// network_scanner_screen.dart
import 'package:flutter/material.dart';
import 'package:network_info_plus/network_info_plus.dart';
import '../services/api_service.dart';

class NetworkScannerScreen extends StatefulWidget {
  const NetworkScannerScreen({super.key});

  @override
  State<NetworkScannerScreen> createState() => _NetworkScannerScreenState();
}

class _NetworkScannerScreenState extends State<NetworkScannerScreen> {
  bool _isLoading = false;
  List<Map<String, dynamic>> _devices = [];
  String _error = "";
  String _scanningSubnet = "";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scanNetwork());
  }

  /// Try to determine a likely /24 subnet from the device's Wi-Fi IP.
  /// Falls back to common local subnet if unavailable.
  Future<String> _getSubnet() async {
    try {
      final info = NetworkInfo();
      final String? wifiIP = await info.getWifiIP();
      if (wifiIP != null && wifiIP.isNotEmpty) {
        final parts = wifiIP.split('.');
        if (parts.length == 4) {
          // return e.g. 192.168.1.0/24
          return "${parts[0]}.${parts[1]}.${parts[2]}.0/24";
        }
      }
    } catch (e) {
      // ignore - we'll use fallback below
      debugPrint("Error getting wifi IP: $e");
    }
    // fallback - common home subnet
    return "192.168.0.0/24";
  }

  Future<void> _scanNetwork({bool showSnackbarOnError = true}) async {
    setState(() {
      _isLoading = true;
      _error = "";
      _devices = [];
      _scanningSubnet = "";
    });

    try {
      final subnet = await _getSubnet();
      setState(() => _scanningSubnet = subnet);

      // ApiService.networkScan expects a subnet and returns List<Map<String,dynamic>>
      // (Make sure your ApiService.networkScan implementation matches this)
      final devices = await ApiService.networkScan(subnet, useScapy: false);

      setState(() {
        _devices = devices;
      });
    } catch (e) {
      final errMsg = e.toString();
      setState(() {
        _error = errMsg;
      });
      if (showSnackbarOnError && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Scan error: $errMsg")));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildDeviceCard(Map<String, dynamic> device) {
    final ip = device['ip']?.toString() ?? "Unknown IP";
    final mac = device['mac']?.toString() ?? "N/A";
    final vendor = device['vendor']?.toString() ?? "N/A";

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        leading: const Icon(Icons.devices, color: Colors.blueAccent),
        title: Text(ip),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            Text("MAC: $mac"),
            const SizedBox(height: 4),
            Text("Vendor: $vendor"),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.copy),
          onPressed: () {
            // copy IP to clipboard (optional)
            // Clipboard.setData(ClipboardData(text: ip));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("Copied $ip to clipboard (not implemented)"),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Error: $_error",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => _scanNetwork(),
                icon: const Icon(Icons.refresh),
                label: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    if (_devices.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("No devices found"),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => _scanNetwork(),
              icon: const Icon(Icons.search),
              label: const Text("Scan Again"),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _scanNetwork(showSnackbarOnError: false),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _devices.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            // top padding + subnet info
            return Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListTile(
                  leading: const Icon(Icons.network_wifi),
                  title: Text("Scanning subnet: $_scanningSubnet"),
                  subtitle: Text("${_devices.length} device(s) found"),
                ),
              ),
            );
          }
          final device = _devices[index - 1];
          return _buildDeviceCard(device);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Network Scanner"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: "Scan",
            onPressed: _isLoading ? null : () => _scanNetwork(),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _buildBody(),
      ),
    );
  }
}
