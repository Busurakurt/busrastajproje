import 'package:flutter/material.dart';

class HeaderHeroCard extends StatelessWidget {
  const HeaderHeroCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.leadingAvatar,
    this.stats = const [],
    this.backgroundColor,
    this.showBack = false, // NEW
    this.showDots = false, // NEW
  });

  final String title;
  final String subtitle;
  final Widget leadingAvatar;
  final List<Widget> stats;
  final Color? backgroundColor;

  final bool showBack; // NEW
  final bool showDots; // NEW

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        children: [
          Container(height: 180, color: backgroundColor ?? cs.primary),
          Positioned.fill(
            top: 0,
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 24, right: 16),
                child: Opacity(
                  opacity: .15,
                  child: Icon(Icons.monitor, size: 88, color: Colors.white),
                ),
              ),
            ),
          ),
          Column(
            children: [
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    if (showBack) const BackButton(color: Colors.white), // NEW
                    if (!showBack) const SizedBox(width: 48), // denge
                    const Spacer(),
                    if (showDots) // NEW
                      const Icon(Icons.more_horiz, color: Colors.white),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.topCenter,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x1A000000),
                          blurRadius: 18,
                          offset: Offset(0, 8)),
                    ],
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: leadingAvatar),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title,
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(subtitle,
                                style: TextStyle(color: Colors.grey.shade600)),
                            const SizedBox(height: 10),
                            Wrap(spacing: 8, children: stats),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ],
      ),
    );
  }
}

class StatPill extends StatelessWidget {
  const StatPill({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(text, style: Theme.of(context).textTheme.titleMedium),
        const Spacer(),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class SoftListTile extends StatelessWidget {
  const SoftListTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.progress, // 0..1 optional
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final double? progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0F000000), blurRadius: 16, offset: Offset(0, 8))
        ],
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: Colors.green.shade700),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(subtitle),
            if (progress != null) ...[
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(value: progress!, minHeight: 8),
              ),
            ]
          ],
        ),
        trailing: const Icon(Icons.more_horiz),
      ),
    );
  }
}
