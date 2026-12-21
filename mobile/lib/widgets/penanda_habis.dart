import 'package:flutter/material.dart';
import '../theme/zenvora_warna.dart';

class PenandaHabis extends StatelessWidget {
  const PenandaHabis({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: ZWarna.galat,
        borderRadius: BorderRadius.circular(ZRadius.penuh),
        boxShadow: [
          BoxShadow(
            color: ZWarna.galat.withValues(alpha: 0.25),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.remove_circle_outline, size: 11, color: ZWarna.putih),
          SizedBox(width: 4),
          Text(
            'STOK HABIS',
            style: TextStyle(
              color: ZWarna.putih,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
