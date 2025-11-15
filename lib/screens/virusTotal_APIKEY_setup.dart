import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../tools/tools.dart';
import 'package:url_launcher/url_launcher.dart';

class VirusTotalKeySetupScreen extends StatefulWidget {
  const VirusTotalKeySetupScreen({super.key});

  @override
  State<VirusTotalKeySetupScreen> createState() =>
      _VirusTotalKeySetupScreenState();
}

class _VirusTotalKeySetupScreenState extends State<VirusTotalKeySetupScreen> {
  final TextEditingController _apiKeyController = TextEditingController();
  final _authService = AuthService();
  bool _isSaving = false;

  Future<void> _saveApiKey() async {
    final apiKey = _apiKeyController.text.trim();
    if (apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your API key.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final uid = _authService.currentUserUid;
    if (uid == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('User not logged in!')));
      setState(() => _isSaving = false);
      return;
    }

    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'virusTotalApiKey': apiKey,
    }, SetOptions(merge: true));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('API Key saved successfully!')),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => VirusTotalToolScreen(apiKey: apiKey)),
    );
  }

  void _openVirusTotalPage() async {
    final Uri vtUrl = Uri.parse('https://www.virustotal.com/gui/my-apikey');

    if (!await launchUrl(vtUrl, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open VirusTotal page')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("VirusTotal API Key Setup"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 30),
            const Text(
              "To use VirusTotal, you need your own free API key.",
              style: TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _openVirusTotalPage,
              icon: const Icon(Icons.open_in_browser),
              label: const Text("Get VirusTotal API Key"),
            ),
            const SizedBox(height: 30),
            TextField(
              controller: _apiKeyController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: "Paste your API key here",
              ),
            ),
            const SizedBox(height: 20),
            _isSaving
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _saveApiKey,
                    child: const Text("Save API Key"),
                  ),
          ],
        ),
      ),
    );
  }
}
