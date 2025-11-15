import 'package:flutter/material.dart';
import '../services/api_service.dart';

class WhoisScreen extends StatefulWidget {
  const WhoisScreen({super.key});

  @override
  State<WhoisScreen> createState() => _WhoisScreenState();
}

class _WhoisScreenState extends State<WhoisScreen> {
  final TextEditingController _domainController = TextEditingController();
  final ApiService _apiService = ApiService();
  Map<String, dynamic>? _whoisData;
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _fetchWhois() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _whoisData = null;
    });

    try {
      final data = await _apiService.getWhois(_domainController.text.trim());
      setState(() {
        _whoisData = data;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("WHOIS Lookup")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _domainController,
              decoration: InputDecoration(
                labelText: "Enter Domain",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton(onPressed: _fetchWhois, child: const Text("Lookup")),
            const SizedBox(height: 20),
            if (_isLoading) const CircularProgressIndicator(),
            if (_errorMessage != null)
              Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
            if (_whoisData != null)
              Expanded(
                child: ListView(
                  children: _whoisData!.entries.map((entry) {
                    return ListTile(
                      title: Text(entry.key),
                      subtitle: Text(entry.value.toString()),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
