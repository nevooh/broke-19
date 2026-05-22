import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../services/home_service.dart';

class CardScreen extends StatefulWidget {
  final Map<String, dynamic> donor;
  final String language;
  const CardScreen({super.key, required this.donor, this.language = 'en'});

  @override
  State<CardScreen> createState() => _CardScreenState();
}

class _CardScreenState extends State<CardScreen> {
  Map<String, dynamic> config = {};
  Map<String, dynamic> translations = {};
  bool loading = true;
  bool downloading = false;
  final screenshotController = ScreenshotController();

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final cfg = await HomeService.getConfig();
    final t = await HomeService.getTranslations(widget.language);
    setState(() {
      config = cfg;
      translations = t;
      loading = false;
    });
  }

  String t(String key) => translations[key] ?? key;

  Color getTierBgColor(String? tier) {
    switch (tier) {
      case 'legend': return const Color(0xFF1A1200);
      case 'big_believer': return const Color(0xFF0D0014);
      case 'ten_club': return const Color(0xFF00091A);
      case 'five_star': return const Color(0xFF001A00);
      case 'dollar': return const Color(0xFF1A1A1A);
      default: return const Color(0xFF0D0D0D);
    }
  }

  Color getTierAccent(String? tier) {
    switch (tier) {
      case 'legend': return Colors.amber;
      case 'big_believer': return Colors.purple;
      case 'ten_club': return Colors.blue;
      case 'five_star': return Colors.green;
      case 'dollar': return Colors.white;
      default: return Colors.grey;
    }
  }

  String getTierEmoji(String? tier) {
    switch (tier) {
      case 'legend': return '👑';
      case 'big_believer': return '🔱';
      case 'ten_club': return '💎';
      case 'five_star': return '⭐';
      case 'dollar': return '💵';
      default: return '🌱';
    }
  }

  String getTierLabel(String? tier) {
    switch (tier) {
      case 'legend': return 'LEGEND';
      case 'big_believer': return 'BIG BELIEVER';
      case 'ten_club': return 'TEN CLUB';
      case 'five_star': return 'FIVE STAR';
      case 'dollar': return 'DOLLAR BELIEVER';
      default: return 'SEED DONOR';
    }
  }

  Widget buildCard() {
    final donor = widget.donor;
    final tier = donor['card_tier'];
    final accent = getTierAccent(tier);
    final bg = getTierBgColor(tier);

    return Container(
      width: 360,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: accent, width: 1.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                config['site_name'] ?? 'BrokeAt19',
                style: TextStyle(
                  color: accent,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              Text(
                getTierEmoji(tier),
                style: const TextStyle(fontSize: 24),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Text(
            donor['name'] ?? 'Anonymous',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            getTierLabel(tier),
            style: TextStyle(
              color: accent,
              fontSize: 11,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 24),
          if (donor['message'] != null &&
              donor['message'].toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Text(
                '"${donor['message']}"',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DONATED',
                    style: TextStyle(
                        color: Colors.grey, fontSize: 10, letterSpacing: 2),
                  ),
                  Text(
                    '\$${donor['amount']}',
                    style: TextStyle(
                      color: accent,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'DONOR',
                    style: TextStyle(
                        color: Colors.grey, fontSize: 10, letterSpacing: 2),
                  ),
                  Text(
                    '#${donor['donor_number'].toString().padLeft(6, '0')}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            height: 1,
            color: accent.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TOTAL RAISED',
                    style: TextStyle(
                        color: Colors.grey, fontSize: 9, letterSpacing: 2),
                  ),
                  Text(
                    '\$${(double.tryParse(config['total_raised']?.toString() ?? '0') ?? 0).toStringAsFixed(2)}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'TOTAL DONORS',
                    style: TextStyle(
                        color: Colors.grey, fontSize: 9, letterSpacing: 2),
                  ),
                  Text(
                    '${config['total_donors'] ?? 0}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
          if (donor['gifted_to'] != null &&
              donor['gifted_to'].toString().isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[800]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Gifted to ${donor['gifted_to']}',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> downloadCard() async {
    setState(() => downloading = true);
    try {
      final image = await screenshotController.captureFromWidget(
        MediaQuery(
          data: const MediaQueryData(),
          child: Material(
            color: Colors.transparent,
            child: buildCard(),
          ),
        ),
        pixelRatio: 3.0,
      );
      final dir = await getApplicationDocumentsDirectory();
      final file = File(
          '${dir.path}/brokeat19_card_${widget.donor['donor_number']}.png');
      await file.writeAsBytes(image);
      await Share.shareXFiles(
        [XFile(file.path)],
        text:
            'I just helped a broke 19 year old become a billionaire 😂 Donor #${widget.donor['donor_number'].toString().padLeft(6, '0')}',
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
    setState(() => downloading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text(
                    'YOU\'RE IN THE\nHALL OF FAME',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Download your card. Share it. Make this go viral.',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  const SizedBox(height: 48),
                  Screenshot(
                    controller: screenshotController,
                    child: buildCard(),
                  ),
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: downloading ? null : downloadCard,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: downloading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.black, strokeWidth: 2),
                            )
                          : const Icon(Icons.download),
                      label: Text(
                        downloading ? 'Preparing...' : 'Download & Share Card',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton(
                      onPressed: () =>
                          Navigator.popUntil(context, (route) => route.isFirst),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: Colors.grey[800]!),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Back to home',
                        style: TextStyle(fontSize: 18),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }
}