// import 'package:flutter/material.dart';
// import '../services/api_service.dart';

// class SSLAnalyzerScreen extends StatefulWidget {
//   const SSLAnalyzerScreen({super.key});

//   @override
//   State<SSLAnalyzerScreen> createState() => _SSLAnalyzerScreenState();
// }

// class _SSLAnalyzerScreenState extends State<SSLAnalyzerScreen> {
//   final TextEditingController _hostController = TextEditingController();
//   final TextEditingController _portController = TextEditingController(
//     text: "443",
//   );
//   bool _isLoading = false;
//   Map<String, dynamic>? _result;

//   Future<void> _analyzeSSL() async {
//     if (_hostController.text.isEmpty) return;

//     setState(() {
//       _isLoading = true;
//       _result = null;
//     });

//     try {
//       final res = await ApiService().analyzeSSL(
//         host: _hostController.text.trim(),
//         port: int.tryParse(_portController.text.trim()) ?? 443,
//       );
//       setState(() {
//         _result = res;
//       });
//     } catch (e) {
//       ScaffoldMessenger.of(
//         context,
//       ).showSnackBar(SnackBar(content: Text("SSL analysis failed: $e")));
//     } finally {
//       setState(() {
//         _isLoading = false;
//       });
//     }
//   }

//   // Colors
//   final Color _bgColor = const Color(0xFF121212);
//   final Color _cardColor = const Color(0xFF1F1F2E);
//   final Color _subCardColor = const Color(0xFF4682B4);
//   final Color _keyColor = Colors.tealAccent;
//   final Color _valueColor = Colors.white;
//   final Color _sectionTitleColor = Colors.cyanAccent;

//   Widget _buildSection(
//     String title,
//     List<Widget> children, {
//     bool isSub = false,
//   }) {
//     return Card(
//       color: isSub ? _subCardColor : _cardColor,
//       elevation: isSub ? 2 : 4,
//       margin: const EdgeInsets.symmetric(vertical: 6),
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       child: Padding(
//         padding: const EdgeInsets.all(12.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               title,
//               style: TextStyle(
//                 fontSize: isSub ? 16 : 18,
//                 fontWeight: FontWeight.bold,
//                 color: _sectionTitleColor,
//               ),
//             ),
//             if (!isSub) const Divider(thickness: 1.2, color: Colors.grey),
//             ...children,
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildKeyValue(
//     String key,
//     dynamic value, {
//     Color? valueColor,
//     bool boldValue = false,
//   }) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 2.0),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             "$key: ",
//             style: TextStyle(
//               fontWeight: FontWeight.bold,
//               fontSize: 14,
//               color: _keyColor,
//             ),
//           ),
//           Expanded(
//             child: Text(
//               value?.toString() ?? '-',
//               style: TextStyle(
//                 fontSize: 14,
//                 color: valueColor ?? _valueColor,
//                 fontWeight: boldValue ? FontWeight.bold : FontWeight.normal,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildNestedMap(Map<String, dynamic> map, {bool isSub = false}) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: map.entries.map((e) {
//         if (e.value is Map<String, dynamic>) {
//           return Padding(
//             padding: const EdgeInsets.only(left: 8.0, top: 4.0),
//             child: _buildSection(e.key, [
//               _buildNestedMap(e.value, isSub: true),
//             ], isSub: true),
//           );
//         } else if (e.value is List) {
//           return Padding(
//             padding: const EdgeInsets.only(left: 8.0, top: 4.0),
//             child: _buildSection(
//               e.key,
//               e.value.map<Widget>((item) {
//                 if (item is Map<String, dynamic>) {
//                   return _buildNestedMap(item, isSub: true);
//                 } else {
//                   return _buildKeyValue("-", item);
//                 }
//               }).toList(),
//               isSub: true,
//             ),
//           );
//         } else {
//           return _buildKeyValue(e.key, e.value);
//         }
//       }).toList(),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: _bgColor,
//       appBar: AppBar(
//         title: const Text("SSL/TLS Analyzer"),
//         backgroundColor: _cardColor,
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Column(
//           children: [
//             // INPUT FIELDS (keeping previous style)
//             Row(
//               children: [
//                 Expanded(
//                   child: TextField(
//                     controller: _hostController,
//                     style: const TextStyle(color: Colors.white),
//                     decoration: InputDecoration(
//                       labelText: "Host (e.g., github.com)",
//                       labelStyle: const TextStyle(color: Colors.white70),
//                       border: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(8),
//                       ),
//                       filled: true,
//                       fillColor: const Color(0xFF1F1F2E),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 10),
//                 SizedBox(
//                   width: 100,
//                   child: TextField(
//                     controller: _portController,
//                     keyboardType: TextInputType.number,
//                     style: const TextStyle(color: Colors.white),
//                     decoration: InputDecoration(
//                       labelText: "Port",
//                       labelStyle: const TextStyle(color: Colors.white70),
//                       border: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(8),
//                       ),
//                       filled: true,
//                       fillColor: const Color(0xFF1F1F2E),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 10),
//             ElevatedButton(
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: Colors.tealAccent,
//                 foregroundColor: Colors.black,
//               ),
//               onPressed: _isLoading ? null : _analyzeSSL,
//               child: _isLoading
//                   ? const CircularProgressIndicator(color: Colors.black)
//                   : const Text("Analyze SSL/TLS"),
//             ),
//             const SizedBox(height: 20),
//             Expanded(
//               child: _result == null
//                   ? const Center(
//                       child: Text(
//                         "Enter host and port to start",
//                         style: TextStyle(color: Colors.white70),
//                       ),
//                     )
//                   : SingleChildScrollView(child: _buildNestedMap(_result!)),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

import 'dart:ui'; // For BackdropFilter
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class SSLAnalyzerScreen extends StatefulWidget {
  const SSLAnalyzerScreen({super.key});

  @override
  State<SSLAnalyzerScreen> createState() => _SSLAnalyzerScreenState();
}

class _SSLAnalyzerScreenState extends State<SSLAnalyzerScreen> {
  final TextEditingController _hostController = TextEditingController();
  final TextEditingController _portController = TextEditingController(
    text: "443",
  );
  bool _isLoading = false;
  Map<String, dynamic>? _result;

  Future<void> _analyzeSSL() async {
    if (_hostController.text.isEmpty) return;

    setState(() {
      _isLoading = true;
      _result = null;
    });

    try {
      final res = await ApiService().analyzeSSL(
        host: _hostController.text.trim(),
        port: int.tryParse(_portController.text.trim()) ?? 443,
      );
      setState(() {
        _result = res;
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("SSL analysis failed: $e")));
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Colors
  final Color _bgColor = const Color(0xFF0D1117);
  final Color _cardColor = const Color(0xFF161B22);
  final Color _subCardColor = Colors.white.withOpacity(0.1); // Frosted effect
  final Color _sectionTitleColor = Colors.tealAccent;
  final Color _keyColor = Colors.cyanAccent;
  final Color _valueColor = Colors.white;

  Widget _buildSection(
    String title,
    List<Widget> children, {
    bool isSub = false,
  }) {
    if (isSub) {
      // Frosted glass effect for nested cards
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8.0, sigmaY: 8.0),
            child: Container(
              decoration: BoxDecoration(
                color: _subCardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white24),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _sectionTitleColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      );
    } else {
      // Main card remains solid
      return Card(
        color: _cardColor,
        elevation: 6,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _sectionTitleColor,
                ),
              ),
              Divider(thickness: 1.2, color: Colors.grey[700]),
              ...children,
            ],
          ),
        ),
      );
    }
  }

  Widget _buildKeyValue(
    String key,
    dynamic value, {
    Color? valueColor,
    bool boldValue = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$key: ",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: _keyColor,
            ),
          ),
          Expanded(
            child: Text(
              value?.toString() ?? '-',
              style: TextStyle(
                fontSize: 14,
                color: valueColor ?? _valueColor,
                fontWeight: boldValue ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNestedMap(Map<String, dynamic> map, {bool isSub = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: map.entries.map((e) {
        if (e.value is Map<String, dynamic>) {
          return Padding(
            padding: const EdgeInsets.only(left: 8.0, top: 6.0),
            child: _buildSection(e.key, [
              _buildNestedMap(e.value, isSub: true),
            ], isSub: true),
          );
        } else if (e.value is List) {
          return Padding(
            padding: const EdgeInsets.only(left: 8.0, top: 6.0),
            child: _buildSection(
              e.key,
              e.value.map<Widget>((item) {
                if (item is Map<String, dynamic>) {
                  return _buildNestedMap(item, isSub: true);
                } else {
                  return _buildKeyValue("-", item);
                }
              }).toList(),
              isSub: true,
            ),
          );
        } else {
          return _buildKeyValue(e.key, e.value);
        }
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: const Text("SSL/TLS Analyzer"),
        backgroundColor: _cardColor,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Input fields
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _hostController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: "Host (e.g., github.com)",
                      labelStyle: const TextStyle(color: Colors.white70),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      filled: true,
                      fillColor: const Color(0xFF21262D),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 100,
                  child: TextField(
                    controller: _portController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: "Port",
                      labelStyle: const TextStyle(color: Colors.white70),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      filled: true,
                      fillColor: const Color(0xFF21262D),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.tealAccent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _isLoading ? null : _analyzeSSL,
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.black)
                  : const Text(
                      "Analyze SSL/TLS",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: _result == null
                  ? const Center(
                      child: Text(
                        "Enter host and port to start",
                        style: TextStyle(color: Colors.white70),
                      ),
                    )
                  : SingleChildScrollView(child: _buildNestedMap(_result!)),
            ),
          ],
        ),
      ),
    );
  }
}
