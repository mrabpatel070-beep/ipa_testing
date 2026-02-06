import 'package:flutter/material.dart';
import '../models/lead_model.dart';

class PriorityBadge extends StatelessWidget {
  final String priority; // Now represents business type
  final bool isLarge;

  const PriorityBadge({Key? key, required this.priority, this.isLarge = false})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    Color color = BusinessType.getColor(priority);
    IconData icon = BusinessType.getIcon(priority);
    String emoji = BusinessType.getEmoji(priority);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isLarge ? 12 : 8,
        vertical: isLarge ? 8 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(isLarge ? 10 : 8),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: isLarge ? 18 : 14),
          SizedBox(width: 6),
          Text(emoji, style: TextStyle(fontSize: isLarge ? 14 : 12)),
          SizedBox(width: 4),
          Text(
            priority,
            style: TextStyle(
              color: color,
              fontSize: isLarge ? 14 : 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// Selection chip for AddLeadScreen
class PrioritySelectionChip extends StatelessWidget {
  final String priority;
  final bool isSelected;
  final VoidCallback onTap;

  const PrioritySelectionChip({
    Key? key,
    required this.priority,
    required this.isSelected,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Color color = BusinessType.getColor(priority);
    IconData icon = BusinessType.getIcon(priority);
    String emoji = BusinessType.getEmoji(priority);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? color : Colors.grey[600], size: 28),
            SizedBox(height: 6),
            Text(emoji, style: TextStyle(fontSize: 16)),
            SizedBox(height: 4),
            Text(
              priority,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? color : Colors.grey[700],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
