import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class VirusTotalToolScreen extends StatefulWidget {
  final String apiKey;

  const VirusTotalToolScreen({super.key, required this.apiKey});

  @override
  State<VirusTotalToolScreen> createState() => _VirusTotalToolScreenState();
}

class _VirusTotalToolScreenState extends State<VirusTotalToolScreen> {
  final TextEditingController _urlController = TextEditingController();
  bool _isLoading = false;
  Map<String, dynamic>? _scanResult;

  Future<void> _scanUrl() async {
    final urlToScan = _urlController.text.trim();
    if (urlToScan.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter a URL.')));
      return;
    }

    setState(() {
      _isLoading = true;
      _scanResult = null;
    });

    try {
      final endpoint = "https://www.virustotal.com/api/v3/urls";
      final response = await http.post(
        Uri.parse(endpoint),
        headers: {"x-apikey": widget.apiKey},
        body: {"url": urlToScan},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final analysisId = data['data']['id'];

        await Future.delayed(const Duration(seconds: 10));

        final resultResponse = await http.get(
          Uri.parse("https://www.virustotal.com/api/v3/analyses/$analysisId"),
          headers: {"x-apikey": widget.apiKey},
        );

        if (resultResponse.statusCode == 200) {
          final resultData = jsonDecode(resultResponse.body);
          final stats = resultData['data']['attributes']['stats'];
          setState(() {
            _scanResult = stats;
          });
        } else {
          setState(() {
            _scanResult = {
              "error":
                  "Failed to retrieve analysis results (${resultResponse.statusCode})",
            };
          });
        }
      } else {
        setState(() {
          _scanResult = {
            "error": "Failed to submit URL (${response.statusCode})",
          };
        });
      }
    } catch (e) {
      setState(() {
        _scanResult = {"error": e.toString()};
      });
    }

    setState(() => _isLoading = false);
  }

  Widget _buildResultCard(String label, int value, Color color, IconData icon) {
    return Card(
      color: Colors.black45,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        trailing: Text(
          value.toString(),
          style: TextStyle(color: color, fontSize: 16),
        ),
      ),
    );
  }

  Widget _buildResults() {
    if (_scanResult == null) return const SizedBox();

    if (_scanResult!.containsKey("error")) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          _scanResult!["error"],
          style: const TextStyle(color: Colors.redAccent, fontSize: 16),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildResultCard(
          "Harmless",
          _scanResult?['harmless'] ?? 0,
          Colors.greenAccent,
          Icons.check_circle,
        ),
        _buildResultCard(
          "Malicious",
          _scanResult?['malicious'] ?? 0,
          Colors.redAccent,
          Icons.warning,
        ),
        _buildResultCard(
          "Suspicious",
          _scanResult?['suspicious'] ?? 0,
          Colors.orangeAccent,
          Icons.error,
        ),
        _buildResultCard(
          "Undetected",
          _scanResult?['undetected'] ?? 0,
          Colors.blueAccent,
          Icons.help_outline,
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            "Scan complete",
            style: TextStyle(color: Colors.grey.shade400),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("VirusTotal URL Scanner"),
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Text field with your previous border color (light blue accent)
            TextField(
              controller: _urlController,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white10,
                labelText: "Enter URL to scan",
                labelStyle: const TextStyle(color: Colors.white70),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: Colors.lightBlueAccent),
                  borderRadius: BorderRadius.circular(15),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: Colors.lightBlueAccent),
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 20),
            // Button color reverted to previous style
            _isLoading
                ? const CircularProgressIndicator(color: Colors.lightBlueAccent)
                : ElevatedButton.icon(
                    onPressed: _scanUrl,
                    icon: const Icon(Icons.search, color: Colors.white),
                    label: const Text(
                      "Scan URL",
                      style: TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.lightBlueAccent, // previous color
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
            const SizedBox(height: 30),
            Expanded(child: SingleChildScrollView(child: _buildResults())),
          ],
        ),
      ),
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:file_picker/file_picker.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';
// import 'dart:io';

// class VirusTotalToolScreen extends StatefulWidget {
//   final String apiKey;

//   const VirusTotalToolScreen({super.key, required this.apiKey});

//   @override
//   State<VirusTotalToolScreen> createState() => _VirusTotalToolScreenState();
// }

// class _VirusTotalToolScreenState extends State<VirusTotalToolScreen> {
//   final TextEditingController _urlController = TextEditingController();
//   bool _isLoading = false;
//   bool _isFileMode = false;
//   Map<String, dynamic>? _scanResult;
//   String? _selectedFileName;

//   // ---------- Helpers ----------
//   Future<Map<String, int>?> _pollAnalysisForStats(
//     String analysisId, {
//     int maxAttempts = 25,
//     Duration delay = const Duration(seconds: 3),
//   }) async {
//     // Poll /analyses/{id} until status == "completed"
//     for (int attempt = 0; attempt < maxAttempts; attempt++) {
//       final resp = await http.get(
//         Uri.parse("https://www.virustotal.com/api/v3/analyses/$analysisId"),
//         headers: {"x-apikey": widget.apiKey},
//       );

//       if (resp.statusCode == 200) {
//         final body = jsonDecode(resp.body);
//         final attrs = body['data']?['attributes'] ?? {};
//         final status = attrs['status'];

//         // Prefer summarized stats if available
//         Map<String, dynamic>? rawStats = attrs['stats'];
//         Map<String, int> stats = {};

//         if (rawStats != null && rawStats.isNotEmpty) {
//           stats = {
//             "harmless": (rawStats['harmless'] ?? 0) is int
//                 ? rawStats['harmless']
//                 : 0,
//             "malicious": (rawStats['malicious'] ?? 0) is int
//                 ? rawStats['malicious']
//                 : 0,
//             "suspicious": (rawStats['suspicious'] ?? 0) is int
//                 ? rawStats['suspicious']
//                 : 0,
//             "undetected": (rawStats['undetected'] ?? 0) is int
//                 ? rawStats['undetected']
//                 : 0,
//           };
//         } else {
//           // Fallback: derive counts from per-engine results
//           final results = attrs['results'];
//           if (results is Map) {
//             final counts = <String, int>{
//               "harmless": 0,
//               "malicious": 0,
//               "suspicious": 0,
//               "undetected": 0,
//             };
//             results.forEach((engine, data) {
//               if (data is Map && data['category'] is String) {
//                 final cat = data['category'] as String;
//                 if (counts.containsKey(cat)) {
//                   counts[cat] = counts[cat]! + 1;
//                 } else {
//                   // treat unknown categories as undetected
//                   counts["undetected"] = counts["undetected"]! + 1;
//                 }
//               } else {
//                 counts["undetected"] = counts["undetected"]! + 1;
//               }
//             });
//             stats = counts;
//           }
//         }

//         // Return as soon as completed (even if some counts are zero)
//         if (status == "completed") {
//           return stats.isNotEmpty
//               ? stats
//               : {
//                   "harmless": 0,
//                   "malicious": 0,
//                   "suspicious": 0,
//                   "undetected": 0,
//                 };
//         }
//       } else if (resp.statusCode == 429) {
//         // rate limited: wait longer this cycle
//         await Future.delayed(const Duration(seconds: 15));
//       }

//       await Future.delayed(delay);
//     }

//     return null; // timed out
//   }

//   // ---------- URL scan ----------
//   Future<void> _scanUrl() async {
//     final urlToScan = _urlController.text.trim();
//     if (urlToScan.isEmpty) {
//       ScaffoldMessenger.of(
//         context,
//       ).showSnackBar(const SnackBar(content: Text('Please enter a URL.')));
//       return;
//     }
//     setState(() {
//       _isLoading = true;
//       _scanResult = null;
//     });

//     try {
//       final resp = await http.post(
//         Uri.parse("https://www.virustotal.com/api/v3/urls"),
//         headers: {"x-apikey": widget.apiKey},
//         body: {"url": urlToScan},
//       );

//       if (resp.statusCode == 200 || resp.statusCode == 201) {
//         final data = jsonDecode(resp.body);
//         final analysisId = data['data']['id'];

//         final stats = await _pollAnalysisForStats(analysisId);
//         setState(() {
//           _scanResult =
//               stats ??
//               {
//                 "error":
//                     "Timed out waiting for analysis. Try again in a few seconds.",
//               };
//         });
//       } else {
//         setState(() {
//           _scanResult = {"error": "Failed to submit URL (${resp.statusCode})"};
//         });
//       }
//     } catch (e) {
//       setState(() => _scanResult = {"error": e.toString()});
//     }

//     setState(() => _isLoading = false);
//   }

//   // ---------- File scan ----------
//   Future<void> _scanFile() async {
//     setState(() {
//       _isLoading = true;
//       _scanResult = null;
//     });

//     try {
//       final result = await FilePicker.platform.pickFiles();
//       if (result == null) {
//         setState(() => _isLoading = false);
//         return;
//       }

//       final file = File(result.files.single.path!);
//       _selectedFileName = result.files.single.name;

//       final request = http.MultipartRequest(
//         'POST',
//         Uri.parse("https://www.virustotal.com/api/v3/files"),
//       );
//       request.headers['x-apikey'] = widget.apiKey;
//       request.files.add(await http.MultipartFile.fromPath('file', file.path));

//       final streamed = await request.send();
//       final resp = await http.Response.fromStream(streamed);

//       if (resp.statusCode == 200 || resp.statusCode == 201) {
//         final data = jsonDecode(resp.body);
//         final analysisId = data['data']['id'];

//         final stats = await _pollAnalysisForStats(analysisId, maxAttempts: 30);
//         setState(() {
//           _scanResult =
//               stats ??
//               {
//                 "error":
//                     "Timed out waiting for analysis. Try again in a few seconds.",
//               };
//         });
//       } else {
//         setState(() {
//           _scanResult = {"error": "File upload failed: ${resp.statusCode}"};
//         });
//       }
//     } catch (e) {
//       setState(() => _scanResult = {"error": e.toString()});
//     }

//     setState(() => _isLoading = false);
//   }

//   // ---------- UI ----------
//   Widget _buildResultCard(String label, int value, Color color, IconData icon) {
//     return Card(
//       color: Colors.black45,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
//       margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
//       child: ListTile(
//         leading: Icon(icon, color: color),
//         title: Text(
//           label,
//           style: const TextStyle(
//             color: Colors.white,
//             fontWeight: FontWeight.bold,
//             fontSize: 16,
//           ),
//         ),
//         trailing: Text(
//           value.toString(),
//           style: TextStyle(color: color, fontSize: 16),
//         ),
//       ),
//     );
//   }

//   Widget _buildResults() {
//     if (_scanResult == null) return const SizedBox();

//     if (_scanResult!.containsKey("error")) {
//       return Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Text(
//           _scanResult!["error"],
//           style: const TextStyle(color: Colors.redAccent, fontSize: 16),
//         ),
//       );
//     }

//     final harmless = (_scanResult?['harmless'] ?? 0) as int;
//     final malicious = (_scanResult?['malicious'] ?? 0) as int;
//     final suspicious = (_scanResult?['suspicious'] ?? 0) as int;
//     final undetected = (_scanResult?['undetected'] ?? 0) as int;

//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.stretch,
//       children: [
//         _buildResultCard(
//           "Harmless",
//           harmless,
//           Colors.greenAccent,
//           Icons.check_circle,
//         ),
//         _buildResultCard(
//           "Malicious",
//           malicious,
//           Colors.redAccent,
//           Icons.warning,
//         ),
//         _buildResultCard(
//           "Suspicious",
//           suspicious,
//           Colors.orangeAccent,
//           Icons.error,
//         ),
//         _buildResultCard(
//           "Undetected",
//           undetected,
//           Colors.blueAccent,
//           Icons.help_outline,
//         ),
//         const SizedBox(height: 10),
//         Center(
//           child: Text(
//             "Scan complete",
//             style: TextStyle(color: Colors.grey.shade400),
//           ),
//         ),
//         if (_selectedFileName != null && _isFileMode)
//           Padding(
//             padding: const EdgeInsets.only(top: 8.0),
//             child: Center(
//               child: Text(
//                 "File: $_selectedFileName",
//                 style: const TextStyle(color: Colors.white54),
//               ),
//             ),
//           ),
//       ],
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.black,
//       appBar: AppBar(
//         title: const Text("VirusTotal Scanner"),
//         backgroundColor: Colors.transparent,
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           children: [
//             ToggleButtons(
//               borderRadius: BorderRadius.circular(12),
//               fillColor: Colors.lightBlueAccent.withOpacity(0.2),
//               selectedColor: Colors.lightBlueAccent,
//               color: Colors.white70,
//               isSelected: [_isFileMode == false, _isFileMode == true],
//               onPressed: (index) {
//                 setState(() {
//                   _isFileMode = index == 1;
//                   _scanResult = null;
//                   _selectedFileName = null;
//                 });
//               },
//               children: const [
//                 Padding(
//                   padding: EdgeInsets.symmetric(horizontal: 16),
//                   child: Text("URL Scan"),
//                 ),
//                 Padding(
//                   padding: EdgeInsets.symmetric(horizontal: 16),
//                   child: Text("File Scan"),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 20),
//             if (!_isFileMode)
//               TextField(
//                 controller: _urlController,
//                 decoration: InputDecoration(
//                   labelText: "Enter URL to scan",
//                   labelStyle: const TextStyle(color: Colors.white70),
//                   enabledBorder: OutlineInputBorder(
//                     borderSide: const BorderSide(color: Colors.lightBlueAccent),
//                     borderRadius: BorderRadius.circular(15),
//                   ),
//                   focusedBorder: OutlineInputBorder(
//                     borderSide: const BorderSide(color: Colors.lightBlueAccent),
//                     borderRadius: BorderRadius.circular(15),
//                   ),
//                 ),
//                 style: const TextStyle(color: Colors.white),
//               ),
//             if (_isFileMode && _selectedFileName != null)
//               Padding(
//                 padding: const EdgeInsets.all(8.0),
//                 child: Text(
//                   "Selected File: $_selectedFileName",
//                   style: const TextStyle(color: Colors.white70),
//                 ),
//               ),
//             const SizedBox(height: 20),
//             _isLoading
//                 ? const CircularProgressIndicator(color: Colors.lightBlueAccent)
//                 : ElevatedButton.icon(
//                     onPressed: _isFileMode ? _scanFile : _scanUrl,
//                     icon: const Icon(Icons.search, color: Colors.white),
//                     label: Text(
//                       _isFileMode ? "Scan File" : "Scan URL",
//                       style: const TextStyle(color: Colors.white),
//                     ),
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: Colors.lightBlueAccent,
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 30,
//                         vertical: 14,
//                       ),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(15),
//                       ),
//                     ),
//                   ),
//             const SizedBox(height: 30),
//             Expanded(child: SingleChildScrollView(child: _buildResults())),
//           ],
//         ),
//       ),
//     );
//   }
// }
