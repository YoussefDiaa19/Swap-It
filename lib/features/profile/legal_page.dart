import 'package:flutter/material.dart';
import '../../core/theme/swap_colors.dart';

class LegalSection {
  final String heading;
  final String body;

  const LegalSection(this.heading, this.body);
}

/// Simple read-only document screen used for Privacy Policy and
/// Terms & Conditions. The text is placeholder copy, not legal advice;
/// replace it with the final wording before release.
class LegalPage extends StatelessWidget {
  final String title;
  final String lastUpdated;
  final List<LegalSection> sections;

  const LegalPage({
    super.key,
    required this.title,
    required this.lastUpdated,
    required this.sections,
  });

  factory LegalPage.privacy() => const LegalPage(
        title: 'Privacy Policy',
        lastUpdated: 'December 2026',
        sections: [
          LegalSection(
            'What we collect',
            'Account details you give us (name, username, email), the items you list, '
                'your messages with other traders, and basic device information used to keep the app secure.',
          ),
          LegalSection(
            'How we use it',
            'To run your account, show your listings, match you with relevant swaps, '
                'process escrow and prevent fraud. We never sell your personal data.',
          ),
          LegalSection(
            'What other users see',
            'Your public profile (name, username, city, bio, rating) and your listings. '
                'Your email and exact address are never shown to other traders.',
          ),
          LegalSection(
            'Your choices',
            'You can edit your profile, hide your location, turn off notifications '
                'and delete your account at any time from Settings.',
          ),
          LegalSection(
            'Contact',
            'Questions about privacy? Email privacy@swapit.app.',
          ),
        ],
      );

  factory LegalPage.terms() => const LegalPage(
        title: 'Terms & Conditions',
        lastUpdated: 'December 2026',
        sections: [
          LegalSection(
            'Using SwapIt',
            'You must be at least 18 years old and provide accurate information. '
                'You are responsible for activity on your account.',
          ),
          LegalSection(
            'Listing items',
            'Only list items you own and are allowed to trade. Descriptions and photos must be honest. '
                'Counterfeit, illegal or dangerous goods are not allowed.',
          ),
          LegalSection(
            'Swaps and escrow',
            'A swap is an agreement between two users. When escrow is used, items are inspected '
                'before release; a swap may be cancelled if an item does not match its listing.',
          ),
          LegalSection(
            'Cash offsets',
            'Optional cash offsets are processed by our payment partner and are subject to their terms.',
          ),
          LegalSection(
            'Account termination',
            'We may suspend accounts that break these terms or harm other users.',
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(
            'Last updated: $lastUpdated',
            style: const TextStyle(fontSize: 12.5, color: SwapColors.muted),
          ),
          for (final section in sections) ...[
            const SizedBox(height: 20),
            Text(
              section.heading,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: SwapColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              section.body,
              style: const TextStyle(
                fontSize: 14,
                color: SwapColors.inkSoft,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
