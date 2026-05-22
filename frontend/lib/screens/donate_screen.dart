import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../services/donate_service.dart';
import 'card_screen.dart';
import '../config.dart';

class DonateScreen extends StatefulWidget {
  final String language;
  const DonateScreen({super.key, this.language = 'en'});

  @override
  State<DonateScreen> createState() => _DonateScreenState();
}

class _DonateScreenState extends State<DonateScreen> {
  Map<String, dynamic> translations = {};
  Map<String, dynamic> config = {};
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final messageController = TextEditingController();
  final amountController = TextEditingController();
  final giftController = TextEditingController();
  bool loading = true;
  bool processing = false;
  bool waitingPayment = false;
  bool showGift = false;
  double selectedAmount = 1.0;
  Map<String, dynamic>? pendingDonor;
  String? pendingInvoiceId;
  WebSocketChannel? _channel;
  Timer? _pollTimer;
  final List<double> quickAmounts = [0.50, 1.0, 5.0, 10.0];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    _channel?.sink.close();
    _pollTimer?.cancel();
    nameController.dispose();
    emailController.dispose();
    messageController.dispose();
    amountController.dispose();
    giftController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    final t = await DonateService.getTranslations(widget.language);
    final cfg = await DonateService.getConfig();
    setState(() {
      translations = t;
      config = cfg;
      loading = false;
    });
  }

  String t(String key) => translations[key] ?? key;

  double get fee => ((selectedAmount + 0.30) / (1 - 0.039)) - selectedAmount;
  double get totalCharge => selectedAmount + fee;

  void listenForPayment(String invoiceId, Map<String, dynamic> donor) {
    try {
      _channel = WebSocketChannel.connect(Uri.parse(AppConfig.wsUrl));
      _channel!.stream.listen((message) {
        final data = jsonDecode(message);
        if (data['type'] == 'donation' && data['invoice_id'] == invoiceId) {
          _pollTimer?.cancel();
          _channel?.sink.close();
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => CardScreen(
                  donor: donor,
                  language: widget.language,
                ),
              ),
            );
          }
        }
      });
    } catch (e) {
      debugPrint('WebSocket error: $e');
    }

    // Fallback poll every 5 seconds
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      final status = await DonateService.checkPayment(invoiceId);
      if (status['paid'] == true) {
        _pollTimer?.cancel();
        _channel?.sink.close();
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => CardScreen(
                donor: donor,
                language: widget.language,
              ),
            ),
          );
        }
      }
    });
  }

  Future<void> pay() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final message = messageController.text.trim();
    final amount = double.tryParse(amountController.text) ?? selectedAmount;
    final giftedTo = showGift ? giftController.text.trim() : null;

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your name'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid email'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => processing = true);

    final payment = await DonateService.initializePayment(
      name: name,
      email: email,
      amount: amount,
      language: widget.language,
      giftedTo: giftedTo,
      message: message,
    );

    setState(() => processing = false);

    if (payment['payment_url'] != null) {
      setState(() {
        waitingPayment = true;
        pendingDonor = payment['donor'];
        pendingInvoiceId = payment['invoice_id'];
      });

      final url = Uri.parse(payment['payment_url']);
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }

      listenForPayment(payment['invoice_id'], payment['donor']);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(payment['error'] ?? 'Payment failed'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

 Widget buildWaitingScreen() {
  return SingleChildScrollView(
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 60),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.amber, width: 2),
            ),
            child: const Center(
              child: CircularProgressIndicator(
                color: Colors.amber,
                strokeWidth: 2,
              ),
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Waiting for\npayment...',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Complete your payment in the browser.\nYour Hall of Fame card will appear automatically.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 15,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 48),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[800]!),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Text('💸', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AMOUNT',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 10,
                        letterSpacing: 2,
                      ),
                    ),
                    Text(
                      '\$${selectedAmount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.amber,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          TextButton(
            onPressed: () => setState(() => waitingPayment = false),
            child: Text(
              'Cancel and go back',
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    ),
  );
}
  Widget buildDonateForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          RichText(
            text: const TextSpan(
              children: [
                TextSpan(
                  text: 'Join the\n',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -2,
                    height: 1.1,
                  ),
                ),
                TextSpan(
                  text: 'mission 💸',
                  style: TextStyle(
                    color: Colors.amber,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -2,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Every cent counts. Fees are on you not me. 😂',
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
          const SizedBox(height: 40),

          // NAME
          _label('YOUR NAME'),
          const SizedBox(height: 8),
          _field(
            controller: nameController,
            hint: 'How you\'ll appear on the Hall of Fame',
          ),
          const SizedBox(height: 20),

          // EMAIL
          _label('EMAIL'),
          const SizedBox(height: 8),
          _field(
            controller: emailController,
            hint: 'For payment confirmation',
            keyboard: TextInputType.emailAddress,
          ),
          const SizedBox(height: 24),

          // AMOUNT BUTTONS
          _label('AMOUNT'),
          const SizedBox(height: 12),
          Row(
            children: quickAmounts.map((amount) {
              final selected = selectedAmount == amount;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() {
                    selectedAmount = amount;
                    amountController.text = amount.toString();
                  }),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: selected ? Colors.amber : Colors.transparent,
                      border: Border.all(
                        color: selected ? Colors.amber : Colors.grey[800]!,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '\$$amount',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: selected ? Colors.black : Colors.grey,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          _field(
            controller: amountController,
            hint: 'Or enter any amount',
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            prefix: '\$ ',
            onChanged: (val) {
              final parsed = double.tryParse(val);
              if (parsed != null) setState(() => selectedAmount = parsed);
            },
          ),
          const SizedBox(height: 16),

          // FEE BREAKDOWN
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF0D0D0D),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[900]!),
            ),
            child: Column(
              children: [
                _feeRow('Your donation', '\$${selectedAmount.toStringAsFixed(2)}', Colors.white),
                const SizedBox(height: 10),
                _feeRow('Processing fee (on you 😂)', '\$${fee.toStringAsFixed(2)}', Colors.grey),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Divider(color: Colors.grey[800], height: 1),
                ),
                _feeRow('Total charged', '\$${totalCharge.toStringAsFixed(2)}', Colors.amber, bold: true),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // MESSAGE
          _label('LEAVE A NOTE'),
          const SizedBox(height: 8),
          _field(
            controller: messageController,
            hint: 'Say something to the future billionaire...',
            maxLines: 3,
          ),
          const SizedBox(height: 20),

          // GIFT
          GestureDetector(
            onTap: () => setState(() => showGift = !showGift),
            child: Row(
              children: [
                Icon(
                  showGift ? Icons.expand_less : Icons.card_giftcard_outlined,
                  color: Colors.amber,
                  size: 18,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Gift this card to someone',
                  style: TextStyle(color: Colors.amber, fontSize: 14),
                ),
              ],
            ),
          ),
          if (showGift) ...[
            const SizedBox(height: 12),
            _field(controller: giftController, hint: 'Recipient name'),
          ],

          const SizedBox(height: 40),

          // PAY BUTTON
          SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              onPressed: processing ? null : pay,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
                disabledBackgroundColor: Colors.amber.withOpacity(0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: processing
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          color: Colors.black, strokeWidth: 2),
                    )
                  : Row(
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
                        const Text('💸', style: TextStyle(fontSize: 20)),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline, color: Colors.grey[700], size: 12),
                const SizedBox(width: 4),
                Text(
                  'Secured by IntaSend',
                  style: TextStyle(color: Colors.grey[700], fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(
          color: Colors.grey,
          fontSize: 11,
          letterSpacing: 2,
        ),
      );

  Widget _field({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
    String? prefix,
    Function(String)? onChanged,
  }) =>
      TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        keyboardType: keyboard,
        maxLines: maxLines,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey[800]),
          prefixText: prefix,
          prefixStyle: const TextStyle(color: Colors.white),
          filled: true,
          fillColor: const Color(0xFF0D0D0D),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.grey[900]!),
            borderRadius: BorderRadius.circular(12),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.amber),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );

  Widget _feeRow(String label, String value, Color valueColor, {bool bold = false}) =>
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      );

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
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Colors.amber))
          : waitingPayment
              ? buildWaitingScreen()
              : buildDonateForm(),
    );
  }
}