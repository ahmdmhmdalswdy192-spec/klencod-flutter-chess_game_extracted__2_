import 'package:flutter/material.dart';
import '../engine/chess_engine.dart';
import 'chess_piece.dart';

/// composant لوحة الشطرنج التفاعلية مع تحديد المربعات، الحركات المشروعة، وسجل اللعب
class ChessBoard extends StatefulWidget {
  const ChessBoard({super.key});

  @override
  State<ChessBoard> createState() => _ChessBoardState();
}

class _ChessBoardState extends State<ChessBoard> {
  late ChessEngine _engine;
  int? _selectedIdx; // فهرس المربع المختار (0-63)
  final Set<int> _legalTargets = {}; // المربعات التي يمكن النقل إليها
  bool _gameOver = false;
  String _resultMessage = '';

  // ألوان اللوحة
  static const Color lightSquare = Color(0xFFEBE4D4);
  static const Color darkSquare = Color(0xFF7C6A4A);
  static const Color selectedColor = Color(0xFFF9E07A);
  static const Color legalMoveColor = Color(0xFF4CAF50);

  @override
  void initState() {
    super.initState();
    _engine = ChessEngine();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildInfoBar(),
        const SizedBox(height: 12),
        Expanded(
          child: Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF5D4037),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.45), blurRadius: 16, offset: const Offset(0, 8)),
                ],
              ),
              child: _buildBoardGrid(),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildBottomBar(),
        const SizedBox(height: 16),
      ],
    );
  }

  // ---------- شريط المعلومات ----------
  Widget _buildInfoBar() {
    final isWhite = _engine.whiteToMove;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: isWhite ? const Color(0xFFD4AF37) : Colors.grey[800],
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(
            isWhite ? '⚪ دور الأبيض' : '⚫ دور الأسود',
            style: TextStyle(
              color: isWhite ? Colors.black87 : Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
      ],
    );
  }

  // ---------- شبكة اللوحة ----------
  Widget _buildBoardGrid() {
    return Column(
      children: List.generate(8, (rank) {
        return Row(
          children: List.generate(8, (file) {
            final idx = rank * 8 + file;
            final squareName = _squareName(idx);
            final piece = _engine.board[idx];
            final isLight = (rank + file) % 2 == 0;
            final isSelected = idx == _selectedIdx;
            final isTarget = _legalTargets.contains(idx);

            Color squareColor;
            if (isSelected) {
              squareColor = selectedColor;
            } else if (isTarget) {
              squareColor = legalMoveColor.withOpacity(0.55);
            } else {
              squareColor = isLight ? lightSquare : darkSquare;
            }

            return GestureDetector(
              onTap: () => _onSquareTapped(idx, squareName),
              child: Container(
                width: 60,
                height: 60,
                color: squareColor,
                child: Center(
                  child: piece != '.'
                      ? ChessPiece(piece: piece, size: 48, isSelected: isSelected)
                      : isTarget
                          ? Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(isLight ? 0.6 : 0.25),
                                shape: BoxShape.circle,
                              ),
                            )
                          : null,
                ),
              ),
            );
          }),
        );
      }),
    );
  }

  // ---------- شريط الأسفل ----------
  Widget _buildBottomBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // سجل الحركات
        SizedBox(
          width: 200,
          height: 220,
          child: Card(
            color: Colors.black.withOpacity(0.35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text(
                    'سجل الحركات',
                    style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: _engine.moveHistory.isEmpty
                      ? const Center(child: Text('لا توجد حركات بعد', style: TextStyle(color: Colors.grey, fontSize: 13)))
                      : ListView.builder(
                          itemCount: _engine.moveHistory.length,
                          itemBuilder: (context, i) {
                            final moveNumber = (i ~/ 2) + 1;
                            final prefix = i % 2 == 0 ? '$moveNumber. ' : '';
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                              child: Text(
                                '$prefix${_engine.moveHistory[i]}',
                                style: const TextStyle(color: Colors.white, fontSize: 13, fontFamily: 'monospace'),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        // أزرار التحكم
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton.icon(
              onPressed: _resetGame,
              icon: const Icon(Icons.restart_alt, size: 20),
              label: const Text('إعادة التشغيل', style: TextStyle(fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD4AF37),
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _engine.moveHistory.isNotEmpty ? _undoMove : null,
              icon: const Icon(Icons.undo, size: 20),
              label: const Text('تراجع', style: TextStyle(fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[700],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------- أدوات ----------
  String _squareName(int index) {
    final file = String.fromCharCode(97 + index % 8);
    final rank = (index ~/ 8) + 1;
    return '$file$rank';
  }

  int _squareIndex(String square) {
    final file = square.codeUnitAt(0) - 97;
    final rank = int.parse(square[1]) - 1;
    return rank * 8 + file;
  }

  bool _isWhitePiece(String piece) => piece == piece.toUpperCase();

  // ---------- معالجة النقر ----------
  void _onSquareTapped(int idx, String squareName) {
    if (_gameOver) return;

    final piece = _engine.board[idx];

    // إذا كان هناك مربع مختار والنقر على هدف مشروع → نفذ النقل
    if (_selectedIdx != null && _legalTargets.contains(idx)) {
      _executeMove(_selectedIdx!, idx);
      return;
    }

    // إذا كان هناك مربع مختار والنقر على قطعة خاصة باللاعب نفسه → تغيير التحديد
    if (_selectedIdx != null &&
        piece != '.' &&
        _engine.whiteToMove == _isWhitePiece(piece)) {
      setState(() {
        _selectedIdx = idx;
        _legalTargets.clear();
        _legalTargets.addAll(_destinationSquares(_engine.legalMovesForSquare(squareName)));
      });
      return;
    }

    // تحديد قطعة جديدة إذا كانت دور اللاعب الحالي
    if (piece != '.' && _engine.whiteToMove == _isWhitePiece(piece)) {
      setState(() {
        _selectedIdx = idx;
        _legalTargets.clear();
        _legalTargets.addAll(_destinationSquares(_engine.legalMovesForSquare(squareName)));
      });
    } else {
      setState(() {
        _selectedIdx = null;
        _legalTargets.clear();
      });
    }
  }

  /// استخراج مربعات الوجهة من رموز الحركات (مثل "e2e4" → e4، "e7e8q" → e8، castling → 면)
  Set<int> _destinationSquares(List<String> moves) {
    final result = <int>{};
    for (final m in moves) {
      if (m.contains('=O-')) {
        // castling: "g1=O-O" → g1
        final parts = m.split('=');
        if (parts.isNotEmpty) {
          result.add(_squareIndex(parts.first));
        }
      } else {
        // إزالةculos الترقِّي (مثل "e8q" → "e8")
        final clean = m.replaceAll(RegExp(r'[qrbn]=?$'), '');
        if (clean.length >= 2) {
          result.add(_squareIndex(clean.substring(clean.length - 2)));
        }
      }
    }
    return result;
  }

  // ---------- تنفيذ النقل ----------
  void _executeMove(int fromIdx, int toIdx) {
    final fromSquare = _squareName(fromIdx);
    final toSquare = _squareName(toIdx);
    final piece = _engine.board[fromIdx];
    final lower = piece.toLowerCase();

    // تحديد الترقِّي
    String promotion = '';
    if (lower == 'p') {
      final promotionRank = _engine.whiteToMove ? 0 : 7;
      if ((toIdx ~/ 8) == promotionRank) {
        promotion = 'q';
      }
    }

    final moveStr = '$fromSquare$toSquare$promotion';
    final success = _engine.move(moveStr);

    // إذا فشلت، جرب castling notation
    if (!success) {
      if (moveStr == 'e1g1' || moveStr == 'e8g8') {
        _engine.move('O-O');
      } else if (moveStr == 'e1c1' || moveStr == 'e8c8') {
        _engine.move('O-O-O');
      }
    }

    setState(() {
      _selectedIdx = null;
      _legalTargets.clear();
      _checkGameOver();
    });
  }

  // ---------- التراجع (إعادة تشغيل مبسطة) ----------
  void _undoMove() {
    _resetGame();
  }

  // ---------- إعادة التشغيل ----------
  void _resetGame() {
    setState(() {
      _engine = ChessEngine();
      _selectedIdx = null;
      _legalTargets.clear();
      _gameOver = false;
      _resultMessage = '';
    });
  }

  // ---------- التحقق من انتهاء اللعبة ----------
  void _checkGameOver() {
    if (_engine.isGameOver) {
      setState(() {
        _gameOver = true;
        if (_engine.result == '1-0') {
          _resultMessage = 'انتصار الأبيض (شاه ومات)!';
        } else if (_engine.result == '0-1') {
          _resultMessage = 'انتصار الأسود (شاه ومات)!';
        } else {
          _resultMessage = 'تعادل!';
        }
      });
      _showGameOverDialog();
    }
  }

  void _showGameOverDialog() {
    Future.delayed(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF1A110C),
          title: const Text(
            'انتهاء اللعبة',
            style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold),
          ),
          content: Text(
            _resultMessage,
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _resetGame();
              },
              child: const Text('لعب مرة أخرى', style: TextStyle(color: Color(0xFFD4AF37))),
            ),
          ],
        ),
      );
    });
  }
}
