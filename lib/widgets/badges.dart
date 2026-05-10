import 'package:flutter/material.dart';
import '../theme/colors.dart';

class NQBadge extends StatelessWidget {
  final String label;
  final Color color, bg;
  const NQBadge({super.key, required this.label, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 5, height: 5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
      ]),
    );
  }
}

class NQIconBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const NQIconBtn({super.key, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32, height: 32,
        decoration: BoxDecoration(
          color: NQColors.surface2,
          border: Border.all(color: NQColors.border),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Center(child: Text(label,
            style: const TextStyle(fontSize: 14, color: NQColors.text2))),
      ),
    );
  }
}