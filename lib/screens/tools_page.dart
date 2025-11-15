import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import 'virusTotal_APIKEY_setup.dart';
import '../tools/tools.dart';

class ToolsPage extends StatelessWidget {
  final _authService = AuthService();

  ToolsPage({super.key});

  Future<void> _openVirusTotalTool(BuildContext context) async {
    final uid = _authService.currentUserUid;
    if (uid == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('User not logged in.')));
      return;
    }

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    final apiKey = doc.data()?['virusTotalApiKey'];

    if (apiKey == null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const VirusTotalKeySetupScreen()),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => VirusTotalToolScreen(apiKey: apiKey)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Pentester's Toolkit")),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.security),
            title: const Text("VirusTotal Scanner"),
            onTap: () => _openVirusTotalTool(context),
          ),
          // other tools...
        ],
      ),
    );
  }
}
