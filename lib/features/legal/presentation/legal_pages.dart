import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import 'info_page.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return InfoPage(
      title: 'Privacy',
      accentWord: 'Policy',
      accentColor: AppColors.brandIndigo,
      icon: LucideIcons.shieldCheck,
      subtitle:
          'AmoraLiv treats your data with the seriousness it deserves. This page explains what we collect, why we collect it, and how you stay in control.',
      lastUpdated: DateTime(2026, 9, 2),
      sections: const [
        InfoSection(
          title: 'What we collect',
          icon: LucideIcons.database,
          paragraphs: [
            'We collect only what is necessary to run AmoraLiv — live rooms, gifts, and chat — and to keep the community safe.',
          ],
          bullets: [
            'Account basics — name, email, phone (if provided), and authentication tokens.',
            'Profile details you choose to add — bio, gender, interests, photos, occupation.',
            'Approximate location — used only if you enable it, for example to surface live rooms near you. Exact coordinates are never shared with other users.',
            'Live activity — rooms you join or host, gifts sent or received, and chat metadata needed for billing and safety.',
            'Usage & device signals — app version, OS, crash logs, and abuse-prevention events.',
            'Payment metadata — Razorpay order IDs, amounts, statuses. We never store card numbers or CVV.',
          ],
        ),
        InfoSection(
          title: 'How we use your data',
          icon: LucideIcons.workflow,
          bullets: [
            'To run the service — sign in, load live rooms, send gifts, and chat.',
            'To keep AmoraLiv safe — detect fraud, enforce community guidelines, and honour bans.',
            'To process payments and payouts via Razorpay and RazorpayX.',
            'To send you transactional and safety notifications via Firebase Cloud Messaging.',
          ],
        ),
        InfoSection(
          title: 'What we do NOT do',
          icon: LucideIcons.ban,
          bullets: [
            'We do not sell your personal information.',
            'We are not a matchmaking or dating service. We do not use your data to pair you as a date.',
            'We do not share your location with other users precisely — only an approximate distance if that feature is on.',
            'We do not read your private messages, except when reported for moderation.',
          ],
        ),
        InfoSection(
          title: 'Your controls',
          icon: LucideIcons.settings,
          bullets: [
            'Edit or delete your profile data at any time.',
            'Turn off location — you can still watch rooms, gift, chat, and go live.',
            'Request full account deletion by contacting support@amoraliv.com.',
          ],
        ),
        InfoSection(
          title: 'Contact',
          icon: LucideIcons.mail,
          paragraphs: [
            'Questions or requests? Reach us at support@amoraliv.com.',
          ],
        ),
      ],
    );
  }
}

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return InfoPage(
      title: 'Terms &',
      accentWord: 'Conditions',
      accentColor: AppColors.brandPink,
      icon: LucideIcons.fileText,
      subtitle:
          'By using AmoraLiv you agree to a few rules that keep the live stage safe, respectful, and fair for everyone.',
      lastUpdated: DateTime(2026, 9, 2),
      sections: const [
        InfoSection(
          title: 'The service',
          icon: LucideIcons.sparkles,
          paragraphs: [
            'AmoraLiv is a live entertainment app: watch rooms, send virtual gifts, chat, comment, share, and go live. It is not a dating or matchmaking product.',
          ],
        ),
        InfoSection(
          title: 'Eligibility',
          icon: LucideIcons.userCheck,
          bullets: [
            'You must be at least 18 years old to use AmoraLiv.',
            'You confirm you are using the app on your own behalf.',
            'You will not create fake profiles or impersonate anyone.',
          ],
        ),
        InfoSection(
          title: 'Community rules',
          icon: LucideIcons.heartHandshake,
          bullets: [
            'Be kind in rooms and chat — harassment, hate speech, and unwanted explicit content are not allowed.',
            'No illegal content, no minors, no violence.',
            'No spam, scams, or off-platform payment requests.',
            'Reports are reviewed by the AmoraLiv team; violations may lead to bans.',
          ],
        ),
        InfoSection(
          title: 'Coins & payments',
          icon: LucideIcons.coins,
          bullets: [
            'Coins are consumable digital credits used to send gifts, join live rooms, and chat.',
            'Purchases are processed by Razorpay in Indian Rupees.',
            'Payouts to eligible creators are processed by RazorpayX to a verified UPI or bank account.',
            'Purchases are non-refundable except where required by law or when authorised by AmoraLiv.',
          ],
        ),
        InfoSection(
          title: 'Content & IP',
          icon: LucideIcons.image,
          bullets: [
            'You retain ownership of content you post or stream, but grant AmoraLiv a licence to host it on the live stage.',
            'AmoraLiv branding and trademarks belong to AmoraLiv.',
          ],
        ),
        InfoSection(
          title: 'Termination',
          icon: LucideIcons.logOut,
          bullets: [
            'You can delete your account at any time.',
            'AmoraLiv may suspend accounts that violate these terms.',
          ],
        ),
        InfoSection(
          title: 'Contact',
          icon: LucideIcons.mail,
          paragraphs: [
            'For any question about these terms, write to legal@amoraliv.com.',
          ],
        ),
      ],
    );
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return InfoPage(
      title: 'About',
      accentWord: 'AmoraLiv',
      accentColor: AppColors.brandCyan,
      icon: LucideIcons.sparkles,
      subtitle:
          'AmoraLiv is a live stage — watch rooms, send gifts, chat, comment, share, and go live. Creators earn. Everyone belongs.',
      sections: const [
        InfoSection(
          title: 'Our mission',
          icon: LucideIcons.compass,
          paragraphs: [
            'We built AmoraLiv for nights when the energy is high: jump into a room, cheer with a gift, or take the stage yourself. It is live entertainment — not matchmaking.',
          ],
        ),
        InfoSection(
          title: 'How it works',
          icon: LucideIcons.zap,
          bullets: [
            'Sign up, add a photo, and you are ready to watch, gift, or go live.',
            'Browse who is live — music, talk, games — and tap into a room.',
            'Send gifts, hop on chat, comment on the feed, or share a moment. Creators earn from every cheer.',
            'Cash out earnings directly to your bank or UPI via RazorpayX.',
          ],
        ),
        InfoSection(
          title: 'Made in India',
          icon: LucideIcons.flag,
          paragraphs: [
            'AmoraLiv is built with love in India. We are a small team obsessed with product quality, safety, and creator support.',
          ],
        ),
      ],
    );
  }
}
