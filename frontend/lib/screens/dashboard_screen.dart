import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:convert';
import '../services/dashboard_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic> config = {};
  Map<String, dynamic> translations = {};
  double totalRaised = 0;
  int donorCount = 0;
  double vaultTarget = 1000000000;
  bool loading = true;
  String currentLanguage = 'en';
  WebSocketChannel? channel;

  // Hall of fame
  List<dynamic> donors = [];
  bool loadingMore = false;
  bool hasMore = true;
  int currentPage = 1;
  final searchController = TextEditingController();
  final scrollController = ScrollController();

  // Leaderboard
  List<dynamic> topByAmount = [];
  List<dynamic> topByNumber = [];
  late TabController tabController;

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: 3, vsync: this);
    loadData();
    connectWebSocket();
    scrollController.addListener(onScroll);
  }

  @override
  void dispose() {
    channel?.sink.close();
    tabController.dispose();
    scrollController.dispose();
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    final dashboard = await DashboardService.getDashboard();
    final t = await DashboardService.getTranslations(currentLanguage);
    final hof = await DashboardService.getHallOfFame(page: 1);
    final lb = await DashboardService.getLeaderboard();
    setState(() {
      config = dashboard['config'] ?? {};
      translations = t;
      totalRaised = (dashboard['total_raised'] ?? 0).toDouble();
      donorCount = dashboard['donor_count'] ?? 0;
      vaultTarget = double.tryParse(config['vault_target'] ?? '1000000000') ?? 1000000000;
      donors = hof['donors'] ?? [];
      hasMore = hof['has_more'] ?? false;
      currentPage = 1;
      topByAmount = lb['top_by_amount'] ?? [];
      topByNumber = lb['top_by_number'] ?? [];
      loading = false;
    });
  }

  Future<void> loadMore() async {
    if (loadingMore || !hasMore) return;
    setState(() => loadingMore = true);
    final hof = await DashboardService.getHallOfFame(
      page: currentPage + 1,
      search: searchController.text,
    );
    setState(() {
      donors.addAll(hof['donors'] ?? []);
      hasMore = hof['has_more'] ?? false;
      currentPage++;
      loadingMore = false;
    });
  }

  Future<void> search(String query) async {
    setState(() => loading = true);
    final hof = await DashboardService.getHallOfFame(page: 1, search: query);
    setState(() {
      donors = hof['donors'] ?? [];
      hasMore = hof['has_more'] ?? false;
      currentPage = 1;
      loading = false;
    });
  }

  void onScroll() {
    if (scrollController.position.pixels >=
        scrollController.position.maxScrollExtent - 200) {
      loadMore();
    }
  }

  void connectWebSocket() {
    try {
      channel = DashboardService.connectLive();
      channel!.stream.listen((message) {
        final data = jsonDecode(message);
        if (data['type'] == 'donation') loadData();
      });
    } catch (e) {
      debugPrint('WebSocket error: $e');
    }
  }

  double get progress => (totalRaised / vaultTarget).clamp(0.0, 1.0);

  String formatMoney(double amount) {
    if (amount >= 1000000000) return '\$${(amount / 1000000000).toStringAsFixed(2)}B';
    if (amount >= 1000000) return '\$${(amount / 1000000).toStringAsFixed(2)}M';
    if (amount >= 1000) return '\$${(amount / 1000).toStringAsFixed(2)}K';
    return '\$${amount.toStringAsFixed(2)}';
  }

  String t(String key) => translations[key] ?? key;

  Color getTierColor(String? tier) {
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

  Widget donorTile(dynamic donor, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[900]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(getTierEmoji(donor['card_tier']),
              style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      donor['name'] ?? 'Anonymous',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '\$${donor['amount']}',
                      style: TextStyle(
                        color: getTierColor(donor['card_tier']),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                if (donor['message'] != null &&
                    donor['message'].toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '"${donor['message']}"',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '#${donor['donor_number'].toString().padLeft(6, '0')}',
                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget leaderboardTile(dynamic donor, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(
          color: index == 0
              ? Colors.amber
              : index == 1
                  ? Colors.grey
                  : index == 2
                      ? Colors.brown
                      : Colors.grey[900]!,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              index == 0
                  ? '🥇'
                  : index == 1
                      ? '🥈'
                      : index == 2
                          ? '🥉'
                          : '#${index + 1}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              donor['name'] ?? 'Anonymous',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          Text(
            '\$${donor['amount']}',
            style: TextStyle(
              color: getTierColor(donor['card_tier']),
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          config['site_name'] ?? 'BrokeAt19',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            onPressed: loadData,
            icon: const Icon(Icons.refresh, color: Colors.white),
          ),
        ],
        bottom: TabBar(
          controller: tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: 'LIVE'),
            Tab(text: 'HALL OF FAME'),
            Tab(text: 'LEADERBOARD'),
          ],
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : TabBarView(
              controller: tabController,
              children: [
                // LIVE TAB
                SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formatMoney(totalRaised),
                                style: const TextStyle(
  color: Colors.white,
  fontSize: 40,
  fontWeight: FontWeight.bold,
  letterSpacing: -2,
),
                              ),
                              Text(t('raised'),
                                  style: const TextStyle(
                                      color: Colors.grey, fontSize: 14)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '$donorCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 40,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -2,
                                ),
                              ),
                              Text(t('believers'),
                                  style: const TextStyle(
                                      color: Colors.grey, fontSize: 14)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(100),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 16,
                          backgroundColor: Colors.grey[900],
                          valueColor: const AlwaysStoppedAnimation<Color>(
                              Colors.white),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${(progress * 100).toStringAsFixed(6)}%',
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 11),
                          ),
                          const Text(
                            '\$1,000,000,000',
                            style: TextStyle(color: Colors.grey, fontSize: 11),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[800]!),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Text('🔒',
                                style: TextStyle(fontSize: 24)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                t('vault_text'),
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 40),
                      Text(
                        '"${config['quote_of_day'] ?? ''}"',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),

                // HALL OF FAME TAB
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: TextField(
                        controller: searchController,
                        style: const TextStyle(color: Colors.white),
                        onChanged: search,
                        decoration: InputDecoration(
                          hintText: 'Search name or donor number...',
                          hintStyle: TextStyle(color: Colors.grey[700]),
                          prefixIcon: const Icon(Icons.search, color: Colors.grey),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.grey[800]!),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: const BorderSide(color: Colors.white),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: donors.length + (loadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == donors.length) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: CircularProgressIndicator(
                                    color: Colors.white),
                              ),
                            );
                          }
                          return donorTile(donors[index], index);
                        },
                      ),
                    ),
                  ],
                ),

                // LEADERBOARD TAB
                DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      TabBar(
                        indicatorColor: Colors.white,
                        labelColor: Colors.white,
                        unselectedLabelColor: Colors.grey,
                        tabs: const [
                          Tab(text: 'TOP AMOUNT'),
                          Tab(text: 'EARLIEST'),
                        ],
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: topByAmount.length,
                              itemBuilder: (context, index) =>
                                  leaderboardTile(topByAmount[index], index),
                            ),
                            ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: topByNumber.length,
                              itemBuilder: (context, index) =>
                                  leaderboardTile(topByNumber[index], index),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}