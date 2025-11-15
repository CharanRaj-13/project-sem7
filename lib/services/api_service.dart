import 'dart:convert';
//import 'dart:io';
import 'dart:async';
import 'package:http/http.dart' as http;

class ApiService {
  //static const String baseUrl = "https://pentester-backend.onrender.com"; // Hosted Server
  static const String baseUrl = "http://127.0.0.1:8000"; // Local Server
  //static const String baseUrl = "http://10.0.2.2:8000";

  Future<Map<String, dynamic>> sendHttpRequest({
    required String url,
    required String method,
    Map<String, dynamic>? headers,
    dynamic body, // can be Map, List, String, etc.
  }) async {
    final endpoint = Uri.parse("$baseUrl/http_request");

    final payload = <String, dynamic>{
      "url": url,
      "method": method,
      "headers": headers,
      "body": body,
    };

    try {
      final res = await http.post(
        endpoint,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(payload),
      );

      // try decode backend response
      final decoded = res.body.isNotEmpty ? jsonDecode(res.body) : {};

      // If backend returns non-200, still return decoded to let UI show server error message
      return {
        "status_code": res.statusCode,
        "response": decoded,
        // convenience fields if your backend mirrors the remote response:
        "headers": decoded is Map && decoded.containsKey('headers')
            ? decoded['headers']
            : {},
        "body": decoded is Map && decoded.containsKey('body')
            ? decoded['body']
            : (decoded is String ? decoded : decoded.toString()),
      };
    } catch (e) {
      // Return structured error so UI can handle gracefully
      return {"status_code": 0, "error": e.toString()};
    }
  }

  // -------------------------
  // Existing toolkit endpoints
  // -------------------------

  // WHOIS lookup
  Future<Map<String, dynamic>> getWhois(String domain) async {
    final response = await http.get(Uri.parse("$baseUrl/whois?domain=$domain"));

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception("Failed to fetch WHOIS data");
    }
  }

  // Port scanner
  static Future<Map<String, dynamic>> scanPorts(String ip, String ports) async {
    final response = await http.get(
      Uri.parse("$baseUrl/scan_ports?ip=$ip&ports=$ports"),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Failed to scan ports");
    }
  }

  // DNS lookup
  static Future<List<String>> dnsLookup(String domain, String type) async {
    final res = await http.get(
      Uri.parse("$baseUrl/dns/lookup?domain=$domain&type=$type"),
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return (data['records'] as List).map((e) => e.toString()).toList();
    } else {
      throw Exception("DNS lookup failed");
    }
  }

  // Reverse DNS lookup
  static Future<List<String>> reverseDns(String ip) async {
    final res = await http.get(Uri.parse("$baseUrl/dns/reverse?ip=$ip"));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return (data['records'] as List).map((e) => e.toString()).toList();
    } else {
      throw Exception("Reverse DNS failed");
    }
  }

  // Network Scanner
  static const Duration _defaultTimeout = Duration(seconds: 20);

  static Future<List<Map<String, dynamic>>> networkScan(
    String subnet, {
    bool useScapy = false,
  }) async {
    final uri = Uri.parse("$baseUrl/network_scan");
    try {
      final payload = {"subnet": subnet, "use_scapy": useScapy};

      final response = await http
          .post(
            uri,
            headers: {"Content-Type": "application/json"},
            body: jsonEncode(payload),
          )
          .timeout(_defaultTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data == null || !data.containsKey('connected_devices')) {
          // backend returned unexpected payload
          throw Exception("Unexpected backend response: ${response.body}");
        }
        final list = List<Map<String, dynamic>>.from(data['connected_devices']);
        return list;
      } else {
        // include body for easier debugging
        throw Exception(
          "Server returned ${response.statusCode}: ${response.body}",
        );
      }
    } on http.ClientException catch (e) {
      throw Exception("Network error: ${e.message}");
    } on FormatException catch (e) {
      throw Exception("Response parse error: ${e.message}");
    }
  }

  //Ping Utility
  static Future<Map<String, dynamic>> pingHost({
    required String host,
    int count = 10,
    int timeout = 2,
    bool fallbackTcp = true,
    int tcpPort = 80,
  }) async {
    final uri = Uri.parse("$baseUrl/api/ping").replace(
      queryParameters: {
        "host": host,
        "count": count.toString(),
        "timeout": timeout.toString(),
        "tcp_fallback": fallbackTcp.toString(),
        "tcp_port": tcpPort.toString(),
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data;
    } else {
      throw Exception("Ping failed: ${response.statusCode} ${response.body}");
    }
  }

  // --- Batch ping ---
  static Future<List<Map<String, dynamic>>> pingBatch({
    required List<String> hosts,
    int count = 10,
    int timeout = 2,
    bool fallbackTcp = true,
    int tcpPort = 80,
    int concurrency = 10,
  }) async {
    final uri = Uri.parse("$baseUrl/api/ping/batch");

    final payload = {
      "hosts": hosts,
      "count": count,
      "timeout": timeout,
      "fallback_tcp": fallbackTcp,
      "tcp_port": tcpPort,
      "concurrency": concurrency,
    };

    final response = await http
        .post(
          uri,
          headers: {"Content-Type": "application/json"},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    } else {
      throw Exception(
        "Batch ping failed: ${response.statusCode} ${response.body}",
      );
    }
  }

  static Future<List<Map<String, dynamic>>> tracerouteHost({
    required String host,
  }) async {
    final res = await http.get(Uri.parse("$baseUrl/api/traceroute?host=$host"));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body); // data is already a List
      return (data as List<dynamic>).cast<Map<String, dynamic>>();
    } else {
      throw Exception("Traceroute failed: ${res.statusCode}");
    }
  }

  // SSL Certificate Analyzer
  Future<Map<String, dynamic>> analyzeSSL({
    required String host,
    int port = 443,
  }) async {
    final uri = Uri.parse("$baseUrl/api/ssl?host=$host&port=$port");
    final res = await http.get(uri);
    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    } else {
      throw Exception(
        "Failed to analyze SSL: ${res.statusCode} ${res.reasonPhrase}",
      );
    }
  }

  // Subdomain Finder
  static Future<List<String>> findSubdomains(String domain) async {
    final uri = Uri.parse("$baseUrl/subdomains?domain=$domain");

    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 30));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);

        if (data is Map && data.containsKey("subdomains")) {
          final subs = data["subdomains"];
          if (subs is List) {
            return subs.map((e) => e.toString()).toList();
          } else {
            throw Exception("Invalid response format: subdomains not a list");
          }
        } else {
          throw Exception("Unexpected response format: ${res.body}");
        }
      } else {
        throw Exception(
          "Subdomain finder failed: ${res.statusCode} ${res.body}",
        );
      }
    } catch (e) {
      throw Exception("Error fetching subdomains: $e");
    }
  }
}
