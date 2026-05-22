import 'package:flutter/material.dart';
import 'dart:async';
import '../services/home_service.dart';
import 'donate_screen.dart';
import 'dashboard_screen.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:convert';
import '../config.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic> config = {};
  Map<String, dynamic> translations = {};
  double totalRaised = 0;
  int donorCount = 0;
  double vaultTarget = 1000000000;
  bool loading = true;
  bool showSplash = true;
  String currentLanguage = 'en';
  late AnimationController animController;
  late Animation<double> fadeAnim;
  double displayedRaised = 0;
  Timer? countTimer;
  Timer? refreshTimer;
  WebSocketChannel? _channel;

  final List<Map<String, String>> languages = [
    {'code': 'en', 'label': 'EN'},
    {'code': 'es', 'label': 'ES'},
    {'code': 'fr', 'label': 'FR'},
    {'code': 'de', 'label': 'DE'},
    {'code': 'pt', 'label': 'PT'},
  ];

@override
void initState() {
  super.initState();
  animController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  connectWebSocket();
  fadeAnim = CurvedAnimation(parent: animController, curve: Curves.easeIn);
  loadData();
  refreshTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
    if (mounted) loadData();
  });
}
 @override
void dispose() {
  animController.dispose();
  countTimer?.cancel();
  refreshTimer?.cancel();
  super.dispose();
  _channel?.sink.close();
}
void connectWebSocket() {
  try {
    _channel = WebSocketChannel.connect(Uri.parse(AppConfig.wsUrl));
    _channel!.stream.listen((message) {
      final data = jsonDecode(message);
      if (data['type'] == 'donation') {
        loadData();
      }
    });
  } catch (e) {
    debugPrint('WebSocket error: $e');
  }
}

  Future<void> loadData() async {
    final dashboard = await HomeService.getDashboard();
    final cfg = await HomeService.getConfig();
    final t = await HomeService.getTranslations(currentLanguage);
    setState(() {
      config = cfg;
      translations = t;
      totalRaised = (dashboard['total_raised'] ?? 0).toDouble();
      donorCount = dashboard['donor_count'] ?? 0;
      vaultTarget = double.tryParse(cfg['vault_target'] ?? '1000000000') ?? 1000000000;
      loading = false;
    });
    if (!animController.isCompleted) animController.forward();
if (displayedRaised == 0) animateCount();
else setState(() => displayedRaised = totalRaised);
  }

  void animateCount() {
    const steps = 80;
    const duration = Duration(milliseconds: 2000);
    final stepDuration = Duration(microseconds: duration.inMicroseconds ~/ steps);
    int step = 0;
    countTimer = Timer.periodic(stepDuration, (timer) {
      step++;
      setState(() => displayedRaised = totalRaised * (step / steps));
      if (step >= steps) {
        timer.cancel();
        setState(() => displayedRaised = totalRaised);
      }
    });
  }

  Future<void> changeLanguage(String lang) async {
    setState(() => currentLanguage = lang);
    final t = await HomeService.getTranslations(lang);
    setState(() => translations = t);
  }

  double get progress => (totalRaised / vaultTarget).clamp(0.0, 1.0);
  double get remaining => vaultTarget - totalRaised;

  String formatFull(double amount) {
    final str = amount.toStringAsFixed(2);
    final parts = str.split('.');
    final intPart = parts[0];
    final decPart = parts[1];
    final buffer = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) buffer.write(',');
      buffer.write(intPart[i]);
    }
    return '\$$buffer.$decPart';
  }

  String t(String key) => translations[key] ?? key;

  Widget langSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: languages.map((lang) {
        final selected = lang['code'] == currentLanguage;
        return GestureDetector(
          onTap: () => changeLanguage(lang['code']!),
          child: Container(
            margin: const EdgeInsets.only(left: 6),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: selected ? Colors.amber : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              lang['label']!,
              style: TextStyle(
                color: selected ? Colors.black : Colors.grey,
                fontSize: 11,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

Widget buildSplash() {
  return GestureDetector(
    onTap: () => setState(() => showSplash = false),
    child: Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.black,
      padding: const EdgeInsets.all(32),
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 40),
            langSelector(),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.1),
                border: Border.all(color: Colors.amber),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'A TRUE STORY',
                style: TextStyle(
                  color: Colors.amber,
                  fontSize: 11,
                  letterSpacing: 3,
                ),
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Before you\ngo further...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 42,
                fontWeight: FontWeight.bold,
                letterSpacing: -2,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(color: Colors.amber, width: 3),
                ),
              ),
              child: Text(
                t('story').isNotEmpty ? t('story') : config['story'] ?? '',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 15,
                  height: 1.9,
                ),
              ),
            ),
            const SizedBox(height: 48),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.amber,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'I\'m in. Let\'s go →',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    ),
  );
}

  Widget buildHome() {
    return FadeTransition(
      opacity: fadeAnim,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // TOP HERO SECTION
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey[900]!),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  langSelector(),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: Colors.green.withOpacity(0.4)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'LIVE',
                              style: TextStyle(
                                color: Colors.green,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    config['site_name'] ?? 'BrokeAt19',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 56,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -3,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Give me 1 billion dollars.\nThank you.',
                    style: TextStyle(
                      color: Colors.amber,
                      fontSize: 16,
                      fontStyle: FontStyle.italic,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            // MONEY SECTION
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey[900]!),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TOTAL RAISED',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 11,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    formatFull(displayedRaised),
                    style: const TextStyle(
                      color: Color(0xFF00E676),
                      fontSize: 44,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '/ \$1,000,000,000.00',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.trending_down,
                          color: Colors.red, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        '${formatFull(remaining)} to go',
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // PROGRESS BAR
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress == 0 ? 0.002 : progress,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF00E676), Colors.amber],
                          ),
                          borderRadius: BorderRadius.circular(100),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${(progress * 100).toStringAsFixed(6)}%',
                        style: const TextStyle(
                            color: Colors.amber, fontSize: 11),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.people,
                              color: Colors.green, size: 13),
                          const SizedBox(width: 4),
                          Text(
                            '$donorCount ${t('believers')}',
                            style: const TextStyle(
                                color: Colors.green, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // STATS ROW
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey[900]!),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _statBox(
                      '\$0.01',
                      'min donation',
                      Colors.amber,
                    ),
                  ),
                  Container(width: 1, height: 40, color: Colors.grey[900]),
                  Expanded(
                    child: _statBox(
                      '5',
                      'languages',
                      Colors.blue,
                    ),
                  ),
                  Container(width: 1, height: 40, color: Colors.grey[900]),
                  Expanded(
                    child: _statBox(
                      '🔒',
                      'vault locked',
                      Colors.red,
                    ),
                  ),
                ],
              ),
            ),

            // VAULT BOX
            Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey[950] ?? Colors.grey[900],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey[800]!),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Text('🔒', style: TextStyle(fontSize: 22)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'VAULT STATUS',
                            style: TextStyle(
                              color: Colors.amber,
                              fontSize: 10,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t('vault_text'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // CTA BUTTONS
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              DonateScreen(language: currentLanguage),
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            t('donate_btn'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text('💸',
                              style: TextStyle(fontSize: 18)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: OutlinedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const DashboardScreen()),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: Colors.grey[700]!),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            t('dashboard_btn'),
                            style: const TextStyle(fontSize: 18),
                          ),
                          const SizedBox(width: 8),
                          const Text('📊',
                              style: TextStyle(fontSize: 18)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // SOCIAL LINKS
            if (config['social_instagram']?.isNotEmpty == true ||
                config['social_tiktok']?.isNotEmpty == true ||
                config['social_twitter']?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'FOLLOW THE JOURNEY',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 10,
                        letterSpacing: 3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (config['social_instagram']?.isNotEmpty == true)
                          _socialBtn('📸 IG', config['social_instagram']!),
                        if (config['social_tiktok']?.isNotEmpty == true)
                          _socialBtn('🎵 TT', config['social_tiktok']!),
                        if (config['social_twitter']?.isNotEmpty == true)
                          _socialBtn('🐦 X', config['social_twitter']!),
                      ],
                    ),
                  ],
                ),
              ),

            // QUOTE
            Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: Colors.amber, width: 3),
                  ),
                ),
                child: Text(
                  '"${config['quote_of_day'] ?? ''}"',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                    height: 1.6,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String value, String label, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 11,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _socialBtn(String label, String handle) {
    return Container(
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[800]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label $handle',
        style: const TextStyle(color: Colors.grey, fontSize: 12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: loading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.amber))
          : SafeArea(
              child: showSplash ? buildSplash() : buildHome(),
            ),
    );
  }
}