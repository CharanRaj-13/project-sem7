import 'package:flutter/material.dart';
import '../services/api_service.dart'; // make sure the path is correct

class SubdomainFinderScreen extends StatefulWidget {
  @override
  _SubdomainFinderScreenState createState() => _SubdomainFinderScreenState();
}

class _SubdomainFinderScreenState extends State<SubdomainFinderScreen> {
  final TextEditingController _controller = TextEditingController();
  List<String> _subdomains = [];
  bool _loading = false;
  String? _errorMessage;

  Future<void> _findSubdomains() async {
    final domain = _controller.text.trim();
    if (domain.isEmpty) return;

    setState(() {
      _loading = true;
      _subdomains = [];
      _errorMessage = null;
    });

    try {
      final results = await ApiService.findSubdomains(domain);
      setState(() {
        _subdomains = results;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Subdomain Finder")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              decoration: InputDecoration(
                labelText: "Enter Domain",
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 12),
            ElevatedButton(
              onPressed: _findSubdomains,
              child: Text("Find Subdomains"),
            ),
            SizedBox(height: 20),
            if (_loading) CircularProgressIndicator(),
            if (_errorMessage != null)
              Text(_errorMessage!, style: TextStyle(color: Colors.red)),
            if (!_loading && _subdomains.isNotEmpty)
              Expanded(
                child: ListView.builder(
                  itemCount: _subdomains.length,
                  itemBuilder: (context, index) {
                    return ListTile(
                      leading: Icon(Icons.link),
                      title: Text(_subdomains[index]),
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
