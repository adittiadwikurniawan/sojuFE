import 'package:flutter/cupertino.dart';

/// Kartu pesan kesalahan ringan yang tampil tepat di bawah kolom input.
class FieldErrorCard extends StatelessWidget {
  const FieldErrorCard({
    super.key,
    required this.message,
    this.margin = const EdgeInsets.only(top: 6),
  });

  final String? message;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final text = message?.trim();
    if (text == null || text.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              CupertinoIcons.exclamationmark_circle_fill,
              size: 15,
              color: Color(0xFFDC2626),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFFB91C1C),
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
