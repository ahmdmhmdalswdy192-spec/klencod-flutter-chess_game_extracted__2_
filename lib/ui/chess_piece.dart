import 'package:flutter/material.dart';
import '../engine/chess_engine.dart';

/// composant قطعة شطرنج مع تأثير بصري متطور (ظل، لمعة معدنية، أنيميشن النقل)
class ChessPiece extends StatelessWidget {
  final String piece; // 'P','N','B','R','Q','K' أو نسختها الصغيرة
  final double size;
  final bool isSelected;
  final bool isMoving;

  const ChessPiece({
    super.key,
    required this.piece,
    this.size = 56,
    this.isSelected = false,
    this.isMoving = false,
  });

  bool get isWhite => piece == piece.toUpperCase();

  IconData _iconData() {
    switch (piece.toLowerCase()) {
      case 'k': return Icons.stars; // ملك
      case 'q': return Icons.workspace_premium; // ملكة
      case 'r': return Icons.emoji_events; // برج
      case 'b': return Icons.change_history; // فيل
      case 'n': return Icons.pets; // حصان
      case 'p': return Icons.person; // بيادق
      default: return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = isWhite ? Colors.white : Colors.black87;
    final shadowColor = Colors.black.withOpacity(0.55);
    final glowColor = isSelected
        ? const Color(0xFFD4AF37).withOpacity(0.35)
        : Colors.transparent;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 10,
            offset: const Offset(3, 5),
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.15),
            blurRadius: 2,
            offset: const Offset(-1, -1),
          ),
          if (isSelected)
            BoxShadow(
              color: glowColor,
              blurRadius: 14,
              spreadRadius: 2,
            ),
        ],
      ),
      child: Transform.scale(
        scale: isMoving ? 0.92 : 1.0,
        child: ShaderMask(
          shaderCallback: (Rect bounds) {
            return LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isWhite
                  ? [Colors.white, Colors.grey[300]!, Colors.grey[500]!]
                  : [Colors.grey[600]!, Colors.grey[900]!, Colors.black],
            ).createShader(bounds);
          },
          blendMode: BlendMode.srcIn,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.transparent,
              border: isSelected
                  ? Border.all(color: const Color(0xFFD4AF37), width: 2.5)
                  : null,
            ),
            child: Center(
              child: Icon(
                _iconData(),
                size: size * 0.62,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
