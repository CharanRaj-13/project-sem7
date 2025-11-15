import 'package:flutter/material.dart';
import '../services/api_service.dart';

class DnsToolsScreen extends StatefulWidget {
  const DnsToolsScreen({Key? key}) : super(key: key);

  @override
  State<DnsToolsScreen> createState() => _DnsToolsScreenState();
}

class _DnsToolsScreenState extends State<DnsToolsScreen> {
  final _domainCtrl = TextEditingController();
  final _ipCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String _recordType = 'A';
  bool _loading = false;
  List<String> _results = [];

  final _recordTypes = const ['A', 'AAAA', 'CNAME', 'MX', 'NS', 'TXT'];

  Future<void> _doLookup() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _results = [];
    });
    try {
      final records = await ApiService.dnsLookup(
        _domainCtrl.text.trim(),
        _recordType,
      );
      setState(() {
        _results = records;
      });
    } catch (e) {
      setState(() {
        _results = ["Error: $e"];
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _doReverse() async {
    if (_ipCtrl.text.trim().isEmpty) {
      setState(() {
        _results = ["Please enter an IP address."];
      });
      return;
    }
    setState(() {
      _loading = true;
      _results = [];
    });
    try {
      final records = await ApiService.reverseDns(_ipCtrl.text.trim());
      setState(() {
        _results = records;
      });
    } catch (e) {
      setState(() {
        _results = ["Error: $e"];
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _domainCtrl.dispose();
    _ipCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Colors.white;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("DNS Tools"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            // DNS Lookup
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "DNS Lookup",
                    style: TextStyle(
                      color: Colors.lightBlueAccent,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _domainCtrl,
                    style: TextStyle(color: textColor),
                    decoration: const InputDecoration(
                      labelText: "Domain (e.g., example.com)",
                      labelStyle: TextStyle(color: Colors.white70),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.white24),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.lightBlueAccent),
                      ),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? "Please enter a domain"
                        : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _recordType,
                    dropdownColor: Colors.grey[900],
                    items: _recordTypes
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(t, style: TextStyle(color: textColor)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _recordType = v ?? 'A'),
                    decoration: const InputDecoration(
                      labelText: "Record Type",
                      labelStyle: TextStyle(color: Colors.white70),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.white24),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.lightBlueAccent),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _loading ? null : _doLookup,
                    icon: const Icon(Icons.search),
                    label: Text(_loading ? "Looking up..." : "Lookup"),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Reverse DNS
            const Text(
              "Reverse DNS (PTR)",
              style: TextStyle(
                color: Colors.lightBlueAccent,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _ipCtrl,
              style: TextStyle(color: textColor),
              decoration: const InputDecoration(
                labelText: "IP Address (e.g., 8.8.8.8)",
                labelStyle: TextStyle(color: Colors.white70),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.white24),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.lightBlueAccent),
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _loading ? null : _doReverse,
              icon: const Icon(Icons.swap_horiz, color: Colors.lightBlueAccent),
              label: const Text(
                "Reverse Lookup",
                style: TextStyle(color: Colors.lightBlueAccent),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.lightBlueAccent),
              ),
            ),
            const SizedBox(height: 24),

            // Results
            const Text(
              "Results",
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white12),
              ),
              padding: const EdgeInsets.all(12),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : (_results.isEmpty)
                  ? const Text(
                      "No results yet.",
                      style: TextStyle(color: Colors.white38),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: _results
                          .map(
                            (r) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                r,
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
