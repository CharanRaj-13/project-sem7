import 'dart:ui';
import 'package:pentester_toolkit_v2/services/auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pentester_toolkit_v2/screens/settings_screen.dart';
import '../tools/tools.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  static const platform = MethodChannel('com.example.storage/info');
  final _authService = AuthService();

  String device = '';
  String processor = '';
  String osVersion = '';
  String batteryLevel = '';
  String totalStorage = 'Fetching...';
  String freeStorage = 'Fetching...';
  String nickname = '';

  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  bool isPanelOpen = false;

  @override
  void initState() {
    super.initState();
    fetchSystemInfo();
    fetchStorageInfo();
    loadNickname();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(-1.0, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  Future<void> loadNickname() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      nickname = prefs.getString('nickname') ?? 'User';
    });
  }

  Future<void> fetchSystemInfo() async {
    final deviceInfo = DeviceInfoPlugin();
    final battery = Battery();
    final batteryPercent = await battery.batteryLevel;
    final androidInfo = await deviceInfo.androidInfo;

    setState(() {
      device = '${androidInfo.manufacturer} ${androidInfo.model}';
      processor = androidInfo.hardware;
      osVersion = 'Android ${androidInfo.version.release}';
      batteryLevel = '$batteryPercent%';
    });
  }

  Future<void> fetchStorageInfo() async {
    try {
      final result = await platform.invokeMethod<Map>('getStorageInfo');
      setState(() {
        totalStorage = '${(result?['total'] ?? 0).toStringAsFixed(2)} GB';
        freeStorage = '${(result?['free'] ?? 0).toStringAsFixed(2)} GB';
      });
    } catch (e) {
      setState(() {
        totalStorage = 'Unavailable';
        freeStorage = 'Unavailable';
      });
    }
  }

  void _onDragUpdate(DragUpdateDetails details) {
    double delta = details.primaryDelta ?? 0;
    double fraction = delta / (MediaQuery.of(context).size.width * 0.75);
    _controller.value += fraction;
  }

  void _onDragEnd(DragEndDetails details) {
    if (_controller.value < 0.5) {
      _controller.reverse();
      setState(() => isPanelOpen = false);
    } else {
      _controller.forward();
      setState(() => isPanelOpen = true);
    }
  }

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

  Widget _glassCard(
    String title,
    String value,
    int index,
    IconData icon,
    double cardHeight,
    double fontSize,
  ) {
    return AnimatedOpacity(
      opacity: 1.0,
      duration: Duration(milliseconds: 500 + index * 200),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        height: cardHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              Colors.white.withOpacity(0.0),
              Colors.white.withOpacity(0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: Colors.white24),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: ListTile(
              leading: Icon(
                icon,
                color: Colors.lightBlueAccent,
                size: fontSize * 1.2,
              ),
              title: Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: fontSize,
                ),
              ),
              subtitle: Text(
                value,
                style: TextStyle(
                  color: Colors.lightBlueAccent,
                  fontSize: fontSize * 0.85,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _welcomeText(double fontSize, double height) {
    return SizedBox(
      height: height,
      child: AnimatedTextKit(
        repeatForever: true,
        animatedTexts: [
          TypewriterAnimatedText(
            'Welcome back, $nickname!',
            textStyle: TextStyle(
              fontSize: fontSize,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
            speed: const Duration(milliseconds: 100),
          ),
        ],
        totalRepeatCount: 1,
        pause: const Duration(milliseconds: 1000),
        displayFullTextOnTap: true,
        stopPauseOnTap: true,
      ),
    );
  }

  Widget _toolButton(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.lightBlueAccent),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      onTap: onTap,
    );
  }

  Widget _sidePanel(double width) {
    return GestureDetector(
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: _onDragEnd,
      child: SlideTransition(
        position: _slideAnimation,
        child: Container(
          width: width * 0.75,
          color: Colors.black87,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Tools",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.lightBlueAccent,
                ),
              ),
              const SizedBox(height: 20),
              _toolButton(Icons.network_check, "Network Scanner", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NetworkScannerScreen(),
                  ),
                );
              }),
              _toolButton(Icons.dns, "DNS Lookup", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DnsToolsScreen(),
                  ),
                );
              }),
              _toolButton(Icons.search, "WHOIS Lookup", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const WhoisScreen()),
                );
              }),
              _toolButton(Icons.settings_ethernet, "Port Scanner", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => PortScannerScreen()),
                );
              }),
              _toolButton(Icons.web, "HTTP Request Builder", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const HttpRequestBuilderScreen(),
                  ),
                );
              }),
              _toolButton(Icons.flash_on, "Ping Utility", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PingScreen()),
                );
              }),
              _toolButton(Icons.route, "Traceroute Utility", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TracerouteScreen(),
                  ),
                );
              }),
              _toolButton(Icons.security, "SSL/TLS Analyzer", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SSLAnalyzerScreen(),
                  ),
                );
              }),
              _toolButton(Icons.public, "Subdomain Finder", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SubdomainFinderScreen(),
                  ),
                );
              }),
              _toolButton(Icons.verified_user, "VirusTotal Scanner", () {
                _openVirusTotalTool(context);
              }),

              _toolButton(Icons.speed, "CloudFlare Speed Test", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const WebSpeedTestScreen(),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context).size;
    final width = media.width;
    final height = media.height;
    final baseFontSize = width * 0.05;
    final cardHeight = height * 0.11;
    final welcomeHeight = height * 0.09;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("System Dashboard"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () {
            setState(() {
              isPanelOpen = !isPanelOpen;
              isPanelOpen ? _controller.forward() : _controller.reverse();
            });
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
              await loadNickname();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: width * 0.05),
            child: ListView(
              children: [
                _welcomeText(baseFontSize, welcomeHeight),
                _glassCard(
                  "Device",
                  device,
                  0,
                  Icons.devices,
                  cardHeight,
                  baseFontSize,
                ),
                _glassCard(
                  "Processor",
                  processor,
                  1,
                  Icons.memory,
                  cardHeight,
                  baseFontSize,
                ),
                _glassCard(
                  "OS Version",
                  osVersion,
                  2,
                  Icons.system_update,
                  cardHeight,
                  baseFontSize,
                ),
                _glassCard(
                  "Battery Level",
                  batteryLevel,
                  3,
                  Icons.battery_charging_full,
                  cardHeight,
                  baseFontSize,
                ),
                _glassCard(
                  "Total Storage",
                  totalStorage,
                  4,
                  Icons.sd_storage,
                  cardHeight,
                  baseFontSize,
                ),
                _glassCard(
                  "Free Storage",
                  freeStorage,
                  5,
                  Icons.storage,
                  cardHeight,
                  baseFontSize,
                ),
              ],
            ),
          ),
          // Dimmed overlay when panel is open
          if (isPanelOpen)
            GestureDetector(
              onTap: () {
                _controller.reverse();
                setState(() => isPanelOpen = false);
              },
              child: Container(color: Colors.black54),
            ),
          if (isPanelOpen)
            Positioned(top: 0, bottom: 0, left: 0, child: _sidePanel(width)),
        ],
      ),
    );
  }
}
