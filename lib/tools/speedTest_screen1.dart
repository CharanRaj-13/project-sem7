import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebSpeedTestScreen extends StatefulWidget {
  const WebSpeedTestScreen({super.key});

  @override
  State<WebSpeedTestScreen> createState() => _WebSpeedTestScreenState();
}

class _WebSpeedTestScreenState extends State<WebSpeedTestScreen> {
  late WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) => setState(() => _isLoading = false),
        ),
      )
      // ..loadRequest(Uri.parse('https://fast.com'));
      ..loadRequest(Uri.parse('https://speed.cloudflare.com'));
    // ..loadRequest(Uri.parse('https://www.speedtest.net'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Cloud Flare Speed Test"),
        backgroundColor: Colors.transparent,
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: Colors.lightBlueAccent),
            ),
        ],
      ),
    );
  }
}
