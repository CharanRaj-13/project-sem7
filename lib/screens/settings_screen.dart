import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../screens/login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool isDarkMode = false;
  String? nickname;
  String? apiKey;
  String appVersion = '';

  final apiKeyController = TextEditingController();
  final nicknameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final info = await PackageInfo.fromPlatform();

    setState(() {
      isDarkMode = prefs.getBool('isDarkMode') ?? false;
      nickname = prefs.getString('nickname') ?? '';
      apiKey = prefs.getString('apiKey') ?? '';
      appVersion = info.version;
      apiKeyController.text = apiKey!;
      nicknameController.text = nickname!;
    });
  }

  Future<void> saveTheme(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', value);
    setState(() {
      isDarkMode = value;
    });
  }

  Future<void> saveApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('apiKey', apiKeyController.text.trim());
    setState(() {
      apiKey = apiKeyController.text.trim();
    });
    Navigator.pop(context);
  }

  Future<void> updateNickname() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nickname', nicknameController.text.trim());
    setState(() {
      nickname = nicknameController.text.trim();
    });
    Navigator.pop(context);
  }

  void _signOut() async {
    await FirebaseAuth.instance.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Settings"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.person, color: Colors.white),
            title: const Text(
              'Edit Nickname',
              style: TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              nickname ?? '',
              style: const TextStyle(color: Colors.white70),
            ),
            onTap: () => showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text("Edit Nickname"),
                content: TextField(controller: nicknameController),
                actions: [
                  TextButton(
                    onPressed: updateNickname,
                    child: const Text("Save"),
                  ),
                ],
              ),
            ),
          ),
          const Divider(color: Colors.white24),

          SwitchListTile(
            title: const Text(
              "Dark Mode",
              style: TextStyle(color: Colors.white),
            ),
            value: isDarkMode,
            onChanged: saveTheme,
            secondary: const Icon(Icons.brightness_6, color: Colors.white),
          ),
          const Divider(color: Colors.white24),

          ListTile(
            leading: const Icon(Icons.vpn_key, color: Colors.white),
            title: const Text("API Key", style: TextStyle(color: Colors.white)),
            subtitle: Text(
              apiKey?.isEmpty ?? true ? 'Not Set' : 'Set',
              style: const TextStyle(color: Colors.white70),
            ),
            onTap: () => showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text("Enter API Key"),
                content: TextField(controller: apiKeyController),
                actions: [
                  TextButton(onPressed: saveApiKey, child: const Text("Save")),
                ],
              ),
            ),
          ),
          const Divider(color: Colors.white24),

          ListTile(
            leading: const Icon(Icons.info, color: Colors.white),
            title: const Text(
              "App Version",
              style: TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              appVersion,
              style: const TextStyle(color: Colors.white70),
            ),
          ),
          const Divider(color: Colors.white24),

          ListTile(
            leading: const Icon(Icons.info_outline, color: Colors.white),
            title: const Text("About", style: TextStyle(color: Colors.white)),
            subtitle: const Text(
              "Pentester's Toolkit App\nDeveloped for Ethical Hacking Learners.",
              style: TextStyle(color: Colors.white70),
            ),
          ),
          const Divider(color: Colors.white24),

          ElevatedButton.icon(
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
            label: const Text("Sign Out"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
