// import 'dart:convert';
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;

// class HttpRequestBuilderScreen extends StatefulWidget {
//   const HttpRequestBuilderScreen({Key? key}) : super(key: key);

//   @override
//   _HttpRequestBuilderScreenState createState() =>
//       _HttpRequestBuilderScreenState();
// }

// class _HttpRequestBuilderScreenState extends State<HttpRequestBuilderScreen> {
//   final TextEditingController _urlController = TextEditingController();
//   final TextEditingController _bodyController = TextEditingController();
//   final TextEditingController _headersController = TextEditingController();

//   String _method = "GET";
//   Map<String, dynamic>? _responseData; // Use a Map to store parsed data
//   String _errorMessage = ""; // Use a separate variable for errors

//   Future<void> _sendRequest() async {
//     final url =
//         "https://pentester-backend.onrender.com/http_request"; // Emulator -> Backend

//     // Clear previous state
//     setState(() {
//       _responseData = null;
//       _errorMessage = "";
//     });

//     try {
//       final Map<String, dynamic> payload = {
//         "url": _urlController.text.trim(),
//         "method": _method,
//         "headers": _headersController.text.isNotEmpty
//             ? jsonDecode(_headersController.text)
//             : null,
//         "body": _bodyController.text.isNotEmpty
//             ? jsonDecode(_bodyController.text)
//             : null,
//       };

//       final response = await http.post(
//         Uri.parse(url),
//         headers: {"Content-Type": "application/json"},
//         body: jsonEncode(payload),
//       );

//       setState(() {
//         _responseData = jsonDecode(response.body);
//       });
//     } catch (e) {
//       setState(() {
//         _errorMessage = "Error: $e";
//       });
//     }
//   }

//   // New helper function to build the formatted response widget
//   Widget _buildFormattedResponse() {
//     if (_errorMessage.isNotEmpty) {
//       return Text(
//         _errorMessage,
//         style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
//       );
//     }

//     if (_responseData == null || _responseData!.isEmpty) {
//       return const Text("No response to display.");
//     }

//     final int statusCode = _responseData!['status_code'] ?? 0;
//     final Map<String, dynamic> headers = Map<String, dynamic>.from(
//       _responseData!['headers'] ?? {},
//     );
//     final String body = _responseData!['body'] ?? 'No body content.';

//     // Convert headers to a list of widgets
//     final headerWidgets = headers.entries
//         .map(
//           (entry) => Padding(
//             padding: const EdgeInsets.only(left: 16.0),
//             child: Text("${entry.key}: ${entry.value}"),
//           ),
//         )
//         .toList();

//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           "Status Code: $statusCode",
//           style: TextStyle(
//             fontWeight: FontWeight.bold,
//             color: statusCode >= 200 && statusCode < 300
//                 ? Colors.green
//                 : Colors.red,
//           ),
//         ),
//         const SizedBox(height: 10),
//         const Text("Headers:", style: TextStyle(fontWeight: FontWeight.bold)),
//         ...headerWidgets,
//         const SizedBox(height: 10),
//         const Text("Body:", style: TextStyle(fontWeight: FontWeight.bold)),
//         SelectableText(body),
//       ],
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("HTTP Request Builder")),
//       body: Padding(
//         padding: const EdgeInsets.all(16),
//         child: SingleChildScrollView(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               TextField(
//                 controller: _urlController,
//                 decoration: const InputDecoration(labelText: "Enter URL"),
//               ),
//               const SizedBox(height: 10),
//               DropdownButton<String>(
//                 value: _method,
//                 items: ["GET", "POST", "PUT", "DELETE"]
//                     .map((m) => DropdownMenuItem(value: m, child: Text(m)))
//                     .toList(),
//                 onChanged: (value) {
//                   setState(() {
//                     _method = value!;
//                   });
//                 },
//               ),
//               const SizedBox(height: 10),
//               TextField(
//                 controller: _headersController,
//                 decoration: const InputDecoration(
//                   labelText: "Headers (JSON format)",
//                   hintText: 'e.g., {"Authorization": "Bearer token"}',
//                 ),
//                 maxLines: 2,
//               ),
//               const SizedBox(height: 10),
//               TextField(
//                 controller: _bodyController,
//                 decoration: const InputDecoration(
//                   labelText: "Body (JSON format)",
//                   hintText: 'e.g., {"key": "value"}',
//                 ),
//                 maxLines: 4,
//               ),
//               const SizedBox(height: 20),
//               ElevatedButton(
//                 onPressed: _sendRequest,
//                 child: const Text("Send Request"),
//               ),
//               const SizedBox(height: 20),
//               const Text(
//                 "Response:",
//                 style: const TextStyle(fontWeight: FontWeight.bold),
//               ),
//               const SizedBox(height: 10),
//               _buildFormattedResponse(), // Call the new function here
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class HttpRequestBuilderScreen extends StatefulWidget {
  const HttpRequestBuilderScreen({Key? key}) : super(key: key);

  @override
  _HttpRequestBuilderScreenState createState() =>
      _HttpRequestBuilderScreenState();
}

class _HttpRequestBuilderScreenState extends State<HttpRequestBuilderScreen> {
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  final TextEditingController _headersController = TextEditingController();

  final ApiService _apiService = ApiService();

  String _method = "GET";
  Map<String, dynamic>? _responseData; // stores the result from ApiService
  String _errorMessage = "";
  bool _isLoading = false;

  Future<void> _sendRequest() async {
    setState(() {
      _responseData = null;
      _errorMessage = "";
      _isLoading = true;
    });

    try {
      // parse headers safely
      Map<String, dynamic>? headers;
      if (_headersController.text.trim().isNotEmpty) {
        try {
          final parsed = jsonDecode(_headersController.text.trim());
          if (parsed is Map<String, dynamic>) {
            headers = parsed;
          } else {
            throw FormatException("Headers must be a JSON object");
          }
        } catch (e) {
          setState(() {
            _errorMessage = "Headers parse error: $e";
            _isLoading = false;
          });
          return;
        }
      }

      // parse body safely (can be object, list or raw string)
      dynamic body;
      if (_bodyController.text.trim().isNotEmpty) {
        final raw = _bodyController.text.trim();
        // try decode json, otherwise send as plain string
        try {
          body = jsonDecode(raw);
        } catch (_) {
          // keep as raw string
          body = raw;
        }
      }

      final result = await _apiService.sendHttpRequest(
        url: _urlController.text.trim(),
        method: _method,
        headers: headers,
        body: body,
      );

      setState(() {
        _responseData = result;
      });
    } catch (e) {
      setState(() {
        _errorMessage = "Unexpected error: $e";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Helper to pretty-print JSON or show plain text
  String _formatBody(dynamic body) {
    if (body == null) return 'No body content.';
    try {
      if (body is String) {
        final parsed = jsonDecode(body);
        return const JsonEncoder.withIndent('  ').convert(parsed);
      } else {
        return const JsonEncoder.withIndent('  ').convert(body);
      }
    } catch (_) {
      return body.toString();
    }
  }

  Widget _buildFormattedResponse() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage.isNotEmpty) {
      return Text(
        _errorMessage,
        style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
      );
    }

    if (_responseData == null || _responseData!.isEmpty) {
      return const Text("No response to display.");
    }

    final int statusCode = _responseData!['status_code'] ?? 0;
    final Map<String, dynamic> headers = Map<String, dynamic>.from(
      _responseData!['headers'] ?? {},
    );
    final dynamic body = _responseData!['body'] ?? _responseData!['response'];

    final headerWidgets = headers.entries
        .map(
          (entry) => Padding(
            padding: const EdgeInsets.only(left: 16.0, bottom: 4.0),
            child: Text("${entry.key}: ${entry.value}"),
          ),
        )
        .toList();

    // If backend returned an 'error' field, show it
    final backendError = _responseData!['error'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Status Code: $statusCode",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: (statusCode >= 200 && statusCode < 300)
                ? Colors.green
                : Colors.red,
          ),
        ),
        const SizedBox(height: 10),
        const Text("Headers:", style: TextStyle(fontWeight: FontWeight.bold)),
        if (headerWidgets.isEmpty)
          const Padding(
            padding: EdgeInsets.only(left: 16.0),
            child: Text("(no headers)"),
          )
        else
          ...headerWidgets,
        const SizedBox(height: 10),
        const Text("Body:", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        SelectableText(_formatBody(body)),
        if (backendError != null) ...[
          const SizedBox(height: 12),
          const Text(
            "Backend Error:",
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
          ),
          SelectableText(backendError.toString()),
        ],
      ],
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    _bodyController.dispose();
    _headersController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("HTTP Request Builder")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _urlController,
                decoration: const InputDecoration(
                  labelText: "Enter URL",
                  hintText: "https://example.com/api",
                ),
              ),
              const SizedBox(height: 10),
              DropdownButton<String>(
                value: _method,
                items: ["GET", "POST", "PUT", "DELETE"]
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _method = value!;
                  });
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _headersController,
                decoration: const InputDecoration(
                  labelText: "Headers (JSON format)",
                  hintText: '{"Authorization":"Bearer ..."}',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bodyController,
                decoration: const InputDecoration(
                  labelText: "Body (JSON or plain text)",
                  hintText: '{"key":"value"} or raw text',
                ),
                maxLines: 6,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  ElevatedButton(
                    onPressed: _isLoading ? null : _sendRequest,
                    child: const Text("Send Request"),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: () {
                      _urlController.clear();
                      _headersController.clear();
                      _bodyController.clear();
                      setState(() {
                        _responseData = null;
                        _errorMessage = "";
                      });
                    },
                    child: const Text("Clear"),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                "Response:",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              _buildFormattedResponse(),
            ],
          ),
        ),
      ),
    );
  }
}
