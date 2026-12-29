import 'package:flutter/material.dart';

/// Premium Green verification card. Preserves the existing verify callback.
class OrganizationGetVerifiedBanner extends StatelessWidget {
  const OrganizationGetVerifiedBanner({
    super.key,
    required this.isDark,
    required this.onVerifyNow,
  });

  final bool isDark;
  final VoidCallback onVerifyNow;

  static const _green = Color(0xFF32B526);

  @override
  Widget build(BuildContext context) {
    final background = isDark ? const Color(0xFF101E12) : const Color(0xFFF1F9F0);
    final border = isDark ? const Color(0xFF295C29) : const Color(0xFFC8E3C4);
    final iconBackground = isDark ? const Color(0xFF1C3920) : const Color(0xFFDDF0D9);
    final accent = isDark ? const Color(0xFF49CD36) : const Color(0xFF24851C);
    final titleColor = isDark ? Colors.white : const Color(0xFF172417);
    final subtitleColor = isDark ? const Color(0xFFA7B7A7) : const Color(0xFF526652);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.verified_outlined, color: accent, size: 30),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Get Verified', style: TextStyle(
                      color: titleColor, fontSize: 18, fontWeight: FontWeight.w800,
                    )),
                    const SizedBox(height: 4),
                    Text('Boost your visibility in Around You AI', style: TextStyle(
                      color: subtitleColor, fontSize: 13, height: 1.35,
                    )),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.auto_awesome_outlined, color: accent, size: 22),
            ],
          ),
          const SizedBox(height: 14),
          Material(
            color: _green,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onVerifyNow,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(child: Text('Verify Now', textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700))),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
