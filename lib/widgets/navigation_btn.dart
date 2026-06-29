import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// ─────────────────────────────────────────────
//  Telegram-style Navigation Bar
// ─────────────────────────────────────────────

/// Drop this widget anywhere you need the nav bar.
/// Pass [currentIndex] and [onTap] from your parent state.
class TelegramNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const TelegramNavBar({
    Key? key,
    required this.currentIndex,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return _TelegramBottomBar(
      currentIndex: currentIndex,
      onTap: onTap,
      items: const [
        _NavItem(
          icon: Icons.chat_bubble_outline,
          activeIcon: Icons.chat_bubble,
          label: 'Chats',
          badge: 3,
        ),
        _NavItem(
          icon: Icons.contacts_outlined,
          activeIcon: Icons.contacts,
          label: 'Contacts',
        ),
        _NavItem(
          icon: Icons.call_outlined,
          activeIcon: Icons.call,
          label: 'Calls',
          badge: 1,
        ),
        _NavItem(
          icon: Icons.settings_outlined,
          activeIcon: Icons.settings,
          label: 'Settings',
        ),
      ],
    );
  }
}

// ─── Internal data model ────────────────────────────────────────────────────

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badge; // 0 = no badge

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badge = 0,
  });
}

// ─── Bottom bar shell ───────────────────────────────────────────────────────

class _TelegramBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<_NavItem> items;

  const _TelegramBottomBar({
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 60 + MediaQuery.of(context).padding.bottom,
      decoration: BoxDecoration(
        // Telegram uses a near-white / dark surface, not pure black or pure white
        color: isDark ? const Color(0xFF1C2733) : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
        child: Row(
          children: List.generate(items.length, (i) {
            return Expanded(
              child: _NavButton(
                item: items[i],
                isActive: i == currentIndex,
                isDark: isDark,
                onTap: () => onTap(i),
              ),
            );
          }),
        ),
      ),
    );
  }
}

// ─── Individual button ──────────────────────────────────────────────────────

class _NavButton extends StatefulWidget {
  final _NavItem item;
  final bool isActive;
  final bool isDark;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.isActive,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scaleAnim;

  // Telegram blue
  static const _activeColor = Color(0xFF2AABEE);

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _scaleAnim = Tween<double>(
      begin: 1.0,
      end: 1.18,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
  }

  @override
  void didUpdateWidget(_NavButton old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !old.isActive) {
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inactiveColor = widget.isDark
        ? const Color(0xFF8D9DB5)
        : const Color(0xFF929292);

    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 60,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon + badge stack
            ScaleTransition(
              scale: _scaleAnim,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Icon
                  Icon(
                    widget.isActive ? widget.item.activeIcon : widget.item.icon,
                    size: 26,
                    color: widget.isActive ? _activeColor : inactiveColor,
                  ),

                  // Badge
                  if (widget.item.badge > 0)
                    Positioned(
                      top: -5,
                      right: -8,
                      child: _Badge(count: widget.item.badge),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 3),

            // Label
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 150),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: widget.isActive ? FontWeight.w600 : FontWeight.w400,
                color: widget.isActive ? _activeColor : inactiveColor,
                letterSpacing: 0.1,
              ),
              child: Text(widget.item.label),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Badge ──────────────────────────────────────────────────────────────────

class _Badge extends StatelessWidget {
  final int count;
  const _Badge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: const BoxDecoration(
        color: Color(0xFFE53935), // red badge like Telegram
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          count > 99 ? '99+' : '$count',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontWeight: FontWeight.bold,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}
