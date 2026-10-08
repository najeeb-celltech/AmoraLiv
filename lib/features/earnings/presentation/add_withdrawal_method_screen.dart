import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AddWithdrawalMethodScreen extends StatefulWidget {
  const AddWithdrawalMethodScreen({super.key});

  @override
  State<AddWithdrawalMethodScreen> createState() =>
      _AddWithdrawalMethodScreenState();
}

class _AddWithdrawalMethodScreenState extends State<AddWithdrawalMethodScreen> {
  void _onAddMethod(String methodName) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final controller = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E28) : Colors.white,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.fromLTRB(
              24,
              16,
              24,
              MediaQuery.paddingOf(ctx).bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF484852)
                          : const Color(0xFFDCDCE0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Add $methodName',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto',
                    color: isDark ? Colors.white : const Color(0xFF1E1E28),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  methodName == 'Virtual Card'
                      ? 'Enter your legal name to issue your instant virtual card'
                      : methodName == 'Crypto'
                          ? 'Enter your USDT (TRC20) or BTC wallet address'
                          : methodName == 'PayPal'
                              ? 'Enter your registered PayPal email address'
                              : 'Enter your verified $methodName account identifier or email',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: isDark
                        ? const Color(0xFF8A8A96)
                        : const Color(0xFF757580),
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: controller,
                  autofocus: true,
                  keyboardType: methodName == 'PayPal'
                      ? TextInputType.emailAddress
                      : TextInputType.text,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black,
                    fontSize: 15,
                  ),
                  decoration: InputDecoration(
                    hintText: methodName == 'Crypto'
                        ? 'Wallet Address'
                        : methodName == 'Virtual Card'
                            ? 'Full Legal Name'
                            : methodName == 'PayPal'
                                ? 'PayPal Email (e.g. user@example.com)'
                                : 'Account ID or Email',
                    hintStyle: TextStyle(
                      color: isDark
                          ? const Color(0xFF6B6B78)
                          : const Color(0xFF9E9EA8),
                    ),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF282834)
                        : const Color(0xFFF6F6F9),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () {
                    final val = controller.text.trim();
                    if (val.isEmpty) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('$methodName details saved successfully!'),
                        backgroundColor: const Color(0xFFFA22CC),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: Container(
                    height: 52,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFFA22CC),
                          Color(0xFF936CE0),
                          Color(0xFF34ACEA),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFA22CC).withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'Confirm & Link',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: isDark
            ? Theme.of(context).scaffoldBackgroundColor
            : const Color(0xFFF9F9FB),
        appBar: AppBar(
          backgroundColor: const Color(0xFFFA22CC),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new,
              color: Colors.white,
              size: 20,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text(
            'Add Withdrawal method',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Roboto',
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          children: [
            // Card 1: Virtual Card
            _buildMethodCard(
              isDark: isDark,
              iconWidget: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF2C2C38)
                      : const Color(0xFFE5E5EA),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 30,
                  height: 20,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5B800),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 3,
                        color: Colors.black.withValues(alpha: 0.35),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            width: 6,
                            height: 4,
                            margin: const EdgeInsets.only(right: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              title: 'Virtual Card',
              bulletPoints: const [
                'Instant virtual card creation',
                'Use for online purchases worldwide',
                'Withdraw up to \$10,000 per day',
              ],
              onAdd: () => _onAddMethod('Virtual Card'),
            ),

            // Card 2: Airwallex
            _buildMethodCard(
              isDark: isDark,
              iconWidget: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF242C3E)
                      : const Color(0xFFE2EDFB),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.airplanemode_active_rounded,
                  color: Color(0xFF2D81FF),
                  size: 26,
                ),
              ),
              title: 'Airwallex',
              bulletPoints: const [
                'Fast international transfers',
                'Low transaction fees',
                'Multi-currency support',
              ],
              onAdd: () => _onAddMethod('Airwallex'),
            ),

            // Card 3: Crypto
            _buildMethodCard(
              isDark: isDark,
              iconWidget: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF2C2C38)
                      : const Color(0xFFE5E5EA),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  '₿',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF222228),
                  ),
                ),
              ),
              title: 'Crypto',
              bulletPoints: const [
                'Bitcoin, Ethereum, USDT supported',
                'Blockchain-secured transactions',
              ],
              onAdd: () => _onAddMethod('Crypto'),
            ),

            // Card 4: Payoneer
            _buildMethodCard(
              isDark: isDark,
              iconWidget: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF213247)
                      : const Color(0xFFE3F0FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0074F0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'P',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ),
              title: 'Payoneer',
              bulletPoints: const [
                'Global payment solution',
                'Multi-currency accounts available',
                'Direct transfer to local bank',
              ],
              onAdd: () => _onAddMethod('Payoneer'),
            ),

            // Card 5: PayPal
            _buildMethodCard(
              isDark: isDark,
              iconWidget: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF16253D)
                      : const Color(0xFFE4F0FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF003087), Color(0xFF0079C1)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'P',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ),
              title: 'PayPal',
              bulletPoints: const [
                'Fast, secure online payouts',
                'Transfer directly to your linked bank or card',
                'Available globally across 200+ countries',
              ],
              onAdd: () => _onAddMethod('PayPal'),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodCard({
    required bool isDark,
    required Widget iconWidget,
    required String title,
    required List<String> bulletPoints,
    required VoidCallback onAdd,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E28) : const Color(0xFFEDEDF2),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? const Color(0xFF2C2C38)
              : const Color(0xFFE0E0E6).withValues(alpha: 0.6),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              iconWidget,
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto',
                    color: isDark ? Colors.white : const Color(0xFF1E1E28),
                  ),
                ),
              ),
              InkWell(
                onTap: onAdd,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF2A2A38) : Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF484856)
                          : const Color(0xFF8E8E93),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    'Add',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Roboto',
                      color: isDark ? Colors.white : const Color(0xFF1E1E28),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...bulletPoints.map(
            (point) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 4.5,
                    height: 4.5,
                    margin: const EdgeInsets.only(top: 7, right: 10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark
                          ? const Color(0xFF8A8A96)
                          : const Color(0xFF6B6B78),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      point,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: isDark
                            ? const Color(0xFF9E9EA8)
                            : const Color(0xFF555562),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
