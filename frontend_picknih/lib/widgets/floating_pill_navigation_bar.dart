import 'package:flutter/material.dart';
import 'package:frontend_picknih/theme/app_colors.dart';

class FloatingPillDestination {
  final IconData icon;
  final IconData? activeIcon;
  final String label;

  const FloatingPillDestination({
    required this.icon,
    required this.label,
    this.activeIcon,
  });
}

class FloatingPillNavigationBar extends StatelessWidget {
  final List<FloatingPillDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const FloatingPillNavigationBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slotWidth = constraints.maxWidth / destinations.length;
            final pillWidth = slotWidth * 1.2;
            final pillLeft =
                (selectedIndex * slotWidth + (slotWidth - pillWidth) / 2)
                    .clamp(0.0, constraints.maxWidth - pillWidth)
                    .toDouble();

            return Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  left: pillLeft,
                  top: 0,
                  bottom: 0,
                  width: pillWidth,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.warmCream,
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(destinations.length, (index) {
                    final destination = destinations[index];
                    final selected = selectedIndex == index;

                    return Expanded(
                      child: Tooltip(
                        message: destination.label,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => onDestinationSelected(index),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 160),
                            switchInCurve: Curves.easeOut,
                            switchOutCurve: Curves.easeIn,
                            child: selected
                                ? _activeDestination(destination)
                                : _inactiveDestination(destination),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _activeDestination(FloatingPillDestination destination) => Row(
    key: ValueKey('${destination.label}-active'),
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(
        destination.activeIcon ?? destination.icon,
        size: 17,
        color: AppColors.primary,
      ),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          destination.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      const SizedBox(width: 4),
      Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(
          color: AppColors.honeyYellow,
          shape: BoxShape.circle,
        ),
      ),
    ],
  );

  Widget _inactiveDestination(FloatingPillDestination destination) => Column(
    key: ValueKey('${destination.label}-inactive'),
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(destination.icon, size: 17, color: AppColors.warmCream),
      const SizedBox(height: 2),
      Text(
        destination.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.warmCream,
          fontSize: 9.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    ],
  );
}
