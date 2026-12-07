import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/swap_colors.dart';

class _Faq {
  final String question;
  final String answer;

  const _Faq(this.question, this.answer);
}

const List<_Faq> _faqs = [
  _Faq(
    'How does a swap work?',
    'Find an item you like, tap "Propose a Swap" and pick one of your own listings to offer. '
        'The owner can accept, decline or counter in chat. Once both sides accept, the swap moves to your Trading Vault.',
  ),
  _Faq(
    'What is SwapIt Escrow?',
    'Both items are shipped to an intermediate checkpoint where authenticity and condition are verified '
        'before being released to each trader. Nobody receives anything until both items pass inspection.',
  ),
  _Faq(
    'What is a cash offset?',
    'If two items are not exactly equal in value, the trader with the cheaper item can add cash to balance the trade. '
        'You can turn this on or off per listing or by default in Settings.',
  ),
  _Faq(
    'What are wishlist priorities?',
    'When you list an item you can rank up to three things you would like in return. '
        'We use them to recommend fair matches and to notify you about relevant new listings.',
  ),
  _Faq(
    'How do I cancel a swap?',
    'You can cancel any time before the items are shipped from the chat screen. '
        'Once items are in escrow, contact support and we will help resolve it.',
  ),
  _Faq(
    'How do I delete my account?',
    'Go to Settings → Delete account. Any swaps currently in escrow need to be completed first.',
  ),
];

/// Help & Support: searchable FAQ, quick contact actions and safety tips.
class HelpSupportPage extends StatefulWidget {
  const HelpSupportPage({super.key});

  @override
  State<HelpSupportPage> createState() => _HelpSupportPageState();
}

class _HelpSupportPageState extends State<HelpSupportPage> {
  static const String _supportEmail = 'support@swapit.app';
  String _query = '';

  List<_Faq> get _filteredFaqs {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _faqs;
    return _faqs
        .where((f) =>
            f.question.toLowerCase().contains(q) ||
            f.answer.toLowerCase().contains(q))
        .toList();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _copyEmail() async {
    await Clipboard.setData(const ClipboardData(text: _supportEmail));
    _snack('Copied $_supportEmail');
  }

  Future<void> _reportProblem() async {
    final controller = TextEditingController();
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(ctx).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Report a problem',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Tell us what went wrong. Screenshots can be added once uploads are live.',
              style: TextStyle(fontSize: 13, color: SwapColors.muted),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              maxLines: 5,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Describe the issue…',
                filled: true,
                fillColor: SwapColors.fill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(backgroundColor: SwapColors.ink),
                child: const Text('Send report'),
              ),
            ),
          ],
        ),
      ),
    );
    final hasText = controller.text.trim().isNotEmpty;
    controller.dispose();
    if (sent == true && mounted) {
      _snack(hasText
          ? "Thanks! We'll get back to you within 24 hours."
          : 'Report was empty, nothing sent.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final faqs = _filteredFaqs;

    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          // Search
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Search help articles',
              prefixIcon: const Icon(Icons.search_rounded, color: SwapColors.muted),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: SwapColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: SwapColors.border),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Quick actions
          Row(
            children: [
              _QuickAction(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Live chat',
                onTap: () => _snack('Live chat with support is coming soon.'),
              ),
              const SizedBox(width: 10),
              _QuickAction(
                icon: Icons.mail_outline_rounded,
                label: 'Email us',
                onTap: _copyEmail,
              ),
              const SizedBox(width: 10),
              _QuickAction(
                icon: Icons.flag_outlined,
                label: 'Report',
                onTap: _reportProblem,
              ),
            ],
          ),

          const SizedBox(height: 24),
          const Text(
            'Frequently asked questions',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: SwapColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          if (faqs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'No results for "$_query". Try another word or contact us.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: SwapColors.muted),
              ),
            )
          else
            Material(
              color: Colors.white,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: SwapColors.border),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < faqs.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    ExpansionTile(
                      shape: const Border(),
                      collapsedShape: const Border(),
                      iconColor: SwapColors.ink,
                      collapsedIconColor: SwapColors.muted,
                      title: Text(
                        faqs[i].question,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: SwapColors.ink,
                        ),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      expandedAlignment: Alignment.centerLeft,
                      children: [
                        Text(
                          faqs[i].answer,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: SwapColors.inkSoft,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

          const SizedBox(height: 24),

          // Safety tips
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SwapColors.fill,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.shield_outlined, size: 20, color: SwapColors.ink),
                    SizedBox(width: 8),
                    Text(
                      'Trade safely',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                SizedBox(height: 10),
                _Tip('Keep all conversations and offers inside SwapIt chat.'),
                _Tip('Use SwapIt Escrow for high-value items.'),
                _Tip('Never share passwords, codes or bank details.'),
                _Tip('Meet in public places for local hand-offs.'),
              ],
            ),
          ),

          const SizedBox(height: 24),
          Center(
            child: TextButton(
              onPressed: _copyEmail,
              style: TextButton.styleFrom(foregroundColor: SwapColors.muted),
              child: const Text('Still need help? $_supportEmail'),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: SwapColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              children: [
                Icon(icon, color: SwapColors.ink),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: SwapColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  final String text;

  const _Tip(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.check_rounded, size: 16, color: SwapColors.success),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, color: SwapColors.inkSoft),
            ),
          ),
        ],
      ),
    );
  }
}
