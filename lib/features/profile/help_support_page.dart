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
        'The owner can accept, decline or withdraw in chat to finalize the trade.',
  ),
  _Faq(
    'What is a cash offset?',
    'If two items are not equal in value, you can add a cash top-up amount when proposing a swap. '
        'You can turn this preference on or off per listing or in Settings.',
  ),
  _Faq(
    'What are wishlist priorities?',
    'When you list an item you can rank up to three things you would like in return '
        'so other traders know what you are looking for.',
  ),
  _Faq(
    'How do I cancel a swap offer?',
    'Before an offer is accepted, open the chat, tap "Manage Offer", and choose Withdraw Offer.',
  ),
  _Faq(
    'How do I delete my account?',
    'Go to Settings → Delete account to request removal of your account and listings.',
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

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final faqs = _filteredFaqs;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          // Search
          TextField(
            onChanged: (value) => setState(() => _query = value),
            style: TextStyle(color: c.ink),
            decoration: InputDecoration(
              hintText: 'Search help articles',
              hintStyle: TextStyle(color: c.subtle),
              prefixIcon: Icon(Icons.search_rounded, color: c.muted),
              filled: true,
              fillColor: c.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: c.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: c.border),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Quick actions
          Row(
            children: [
              _QuickAction(
                icon: Icons.mail_outline_rounded,
                label: 'Email us ($_supportEmail)',
                onTap: _copyEmail,
              ),
            ],
          ),

          const SizedBox(height: 24),
          Text(
            'Frequently asked questions',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 8),
          if (faqs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'No results for "$_query". Try another word or contact us.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.muted),
              ),
            )
          else
            Material(
              color: c.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: c.border),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < faqs.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    ExpansionTile(
                      shape: const Border(),
                      collapsedShape: const Border(),
                      iconColor: c.ink,
                      collapsedIconColor: c.muted,
                      title: Text(
                        faqs[i].question,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      expandedAlignment: Alignment.centerLeft,
                      children: [
                        Text(
                          faqs[i].answer,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: c.inkSoft,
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
              color: c.fill,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.shield_outlined, size: 20, color: c.ink),
                    const SizedBox(width: 8),
                    Text(
                      'Trade safely',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const _Tip('Keep all conversations and offers inside SwapIt chat.'),
                const _Tip('Inspect item condition thoroughly before completing a swap.'),
                const _Tip('Never share passwords, codes or bank details.'),
                const _Tip('Meet in public places for local hand-offs.'),
              ],
            ),
          ),

          const SizedBox(height: 24),
          Center(
            child: TextButton(
              onPressed: _copyEmail,
              style: TextButton.styleFrom(foregroundColor: c.muted),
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
    final c = context.swapColors;
    return Expanded(
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: c.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              children: [
                Icon(icon, color: c.ink),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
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
    final c = context.swapColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.check_rounded, size: 16, color: c.success),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, color: c.inkSoft),
            ),
          ),
        ],
      ),
    );
  }
}
