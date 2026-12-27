import 'dart:convert';

/// محرك الشطرنج — منطق لعب كامل (قوانين القطع، شاه ومات، تعادل، نقل خاص، ترقِّي)
///
/// اللوحة الداخلية: قائمة من 64 مربعاً، الفهرس = rank * 8 + file
///   rank 0 = الصف الثامن (أسود)، rank 7 = الصف الأول (أبيض) — من وجهة نظر الأبيض
///   القطع: 'P','N','B','R','Q','K' للأبيض، 'p','n','b','r','q','k' للأسود، '.' للفارغ

class ChessEngine {
  static const List<String> _initialBoard = [
    'r', 'n', 'b', 'q', 'k', 'b', 'n', 'r', // rank 8
    'p', 'p', 'p', 'p', 'p', 'p', 'p', 'p', // rank 7
    '.', '.', '.', '.', '.', '.', '.', '.', // rank 6
    '.', '.', '.', '.', '.', '.', '.', '.', // rank 5
    '.', '.', '.', '.', '.', '.', '.', '.', // rank 4
    '.', '.', '.', '.', '.', '.', '.', '.', // rank 3
    'P', 'P', 'P', 'P', 'P', 'P', 'P', 'P', // rank 2
    'R', 'N', 'B', 'Q', 'K', 'B', 'N', 'R', // rank 1
  ];

  // ---------- حالة اللعبة ----------
  late List<String> _board;
  bool _whiteToMove = true;
  int _halfmoveClock = 0;
  int _fullmoveNumber = 1;
  String? _enPassantTarget; // مربع الإांत passant (مثل "e3") أو null
  final List<int> _castlingRights = [1, 1, 1, 1]; // K, Q, k, q
  final List<String> _moveHistory = []; // بالمue notation (SAN مبسط)

  // ---------- getters ----------
  List<String> get board => List.unmodifiable(_board);
  bool get whiteToMove => _whiteToMove;
  int get halfmoveClock => _halfmoveClock;
  int get fullmoveNumber => _fullmoveNumber;
  String? get enPassantTarget => _enPassantTarget;
  List<String> get moveHistory => List.unmodifiable(_moveHistory);
  bool get isGameOver => _isCheckmate() || _isStalemate() || _isInsufficientMaterial() || _halfmoveClock >= 100;
  String? get result {
    if (!_isCheckmate() && !_isStalemate() && !_isInsufficientMaterial() && _halfmoveClock < 100) return null;
    if (_isCheckmate()) return _whiteToMove ? '0-1' : '1-0';
    return '1/2-1/2';
  }
  String get turnText => _whiteToMove ? 'دور الأبيض' : 'دور الأسود';

  // ---------- إنشاء لعبة جديدة ----------
  ChessEngine({List<String>? board, bool whiteToMove = true}) {
    _board = board ?? List<String>.from(_initialBoard);
    _whiteToMove = whiteToMove;
  }

  // ---------- أدوات مساعدة ----------
  int _squareIndex(String square) {
    final file = square.codeUnitAt(0) - 97; // 'a' = 0
    final rank = int.parse(square[1]) - 1;
    return rank * 8 + file;
  }

  String _squareName(int index) {
    final file = String.fromCharCode(97 + index % 8);
    final rank = (index ~/ 8) + 1;
    return '$file$rank';
  }

  bool _isValidIdx(int idx) => idx >= 0 && idx < 64;

  bool _isWhitePiece(String piece) => piece == piece.toUpperCase();
  bool _isBlackPiece(String piece) => piece == piece.toLowerCase();
  bool _isOwn(String piece, bool white) => _isWhitePiece(piece) == white;

  // تحريك الملك
  int _findKing(bool white) {
    final target = white ? 'K' : 'k';
    return _board.indexWhere((p) => p == target);
  }

  // هل المربع تحت هجوم الخصم؟
  bool _isSquareAttacked(int sq, bool byWhite) {
    for (int i = 0; i < 64; i++) {
      final p = _board[i];
      if (p == '.' || _isOwn(p, byWhite)) continue;
      if (_pieceAttacks(i, sq, byWhite)) return true;
    }
    return false;
  }

  bool _pieceAttacks(int from, int to, bool byWhite) {
    final p = _board[from];
    final lower = p.toLowerCase();
    final dr = (to ~/ 8) - (from ~/ 8);
    final df = (to % 8) - (from % 8);

    switch (lower) {
      case 'p':
        final dir = byWhite ? -1 : 1;
        return df.abs() == 1 && dr == dir;
      case 'n':
        return (dr.abs() == 2 && df.abs() == 1) || (dr.abs() == 1 && df.abs() == 2);
      case 'b':
        return dr.abs() == df.abs() && _pathClear(from, to);
      case 'r':
        return (dr == 0 || df == 0) && _pathClear(from, to);
      case 'q':
        return (dr == 0 || df == 0 || dr.abs() == df.abs()) && _pathClear(from, to);
      case 'k':
        return dr.abs() <= 1 && df.abs() <= 1;
    }
    return false;
  }

  bool _pathClear(int from, int to) {
    final dr = (to ~/ 8) - (from ~/ 8);
    final df = (to % 8) - (from % 8);
    int sr, sf;
    if (dr == 0) {
      sr = 0; sf = df > 0 ? 1 : -1;
    } else if (df == 0) {
      sr = dr > 0 ? 1 : -1; sf = 0;
    } else {
      sr = dr > 0 ? 1 : -1; sf = df > 0 ? 1 : -1;
    }
    int r = (from ~/ 8) + sr;
    int f = (from % 8) + sf;
    while (r != (to ~/ 8) || f != (to % 8)) {
      if (_board[r * 8 + f] != '.') return false;
      r += sr; f += sf;
    }
    return true;
  }

  // ---------- الحركات المستهدفة لقطعة (قبل تصفية الملك) ----------
  List<String> _rawTargets(int sq) {
    final p = _board[sq];
    if (p == '.') return [];
    final lower = p.toLowerCase();
    final targets = <String>[];

    switch (lower) {
      case 'p':
        targets.addAll(_pawnRawTargets(sq));
        break;
      case 'n':
        for (final off in [-21, -19, -12, -8, 8, 12, 19, 21]) {
          final idx = sq + off;
          if (!_isValidIdx(idx)) continue;
          final df = (idx % 8) - (sq % 8);
          if (df.abs() > 2) continue;
          final t = _board[idx];
          if (t == '.' || !_isOwn(t, _whiteToMove)) targets.add(_squareName(idx));
        }
        break;
      case 'b':
      case 'r':
      case 'q':
        final offsets = _slidingOffsets(lower);
        for (final off in offsets) {
          int idx = sq + off;
          while (_isValidIdx(idx)) {
            final df = (idx % 8) - (sq % 8);
            if (off.abs() == 9 || off.abs() == 7) { if (df.abs() != 1) break; }
            else if (off.abs() == 8) { if (df != 0) break; }
            else if (off.abs() == 1) { if (df.abs() != 1) break; }
            final t = _board[idx];
            if (t == '.') {
              targets.add(_squareName(idx));
            } else {
              if (!_isOwn(t, _whiteToMove)) targets.add(_squareName(idx));
              break;
            }
            idx += off;
          }
        }
        break;
      case 'k':
        for (final off in [-9, -8, -7, -1, 1, 7, 8, 9]) {
          final idx = sq + off;
          if (!_isValidIdx(idx)) continue;
          final df = (idx % 8) - (sq % 8);
          if (df.abs() > 1) continue;
          final t = _board[idx];
          if (t == '.' || !_isOwn(t, _whiteToMove)) targets.add(_squareName(idx));
        }
        targets.addAll(_castlingRawTargets(sq));
        break;
    }
    return targets;
  }

  List<int> _slidingOffsets(String lower) {
    switch (lower) {
      case 'r': return [-8, -1, 1, 8];
      case 'b': return [-9, -7, 7, 9];
      case 'q': return [-9, -8, -7, -1, 1, 7, 8, 9];
      default: return <int>[];
    }
  }

  List<String> _pawnRawTargets(int sq) {
    final p = _board[sq];
    final isWhite = _isWhitePiece(p);
    final dir = isWhite ? -1 : 1;
    final startRank = isWhite ? 6 : 1;
    final promoRank = isWhite ? 0 : 7;
    final targets = <String>[];

    int oneStep = sq + dir * 8;
    if (_isValidIdx(oneStep) && _board[oneStep] == '.') {
      if ((oneStep ~/ 8) == promoRank) {
        targets.addAll(['${_squareName(oneStep)}=Q', '${_squareName(oneStep)}=R', '${_squareName(oneStep)}=B', '${_squareName(oneStep)}=N']);
      } else {
        targets.add(_squareName(oneStep));
        if ((sq ~/ 8) == startRank) {
          int twoStep = sq + dir * 16;
          if (_isValidIdx(twoStep) && _board[twoStep] == '.') targets.add(_squareName(twoStep));
        }
      }
    }

    for (final df in [-1, 1]) {
      final f = (sq % 8) + df;
      if (f < 0 || f > 7) continue;
      int ti = sq + dir * 8 + df;
      if (!_isValidIdx(ti)) continue;
      if ((ti % 8) != f) continue;
      final t = _board[ti];
      if (t != '.' && !_isOwn(t, isWhite)) {
        if ((ti ~/ 8) == promoRank) {
          targets.addAll(['${_squareName(ti)}=Q', '${_squareName(ti)}=R', '${_squareName(ti)}=B', '${_squareName(ti)}=N']);
        } else {
          targets.add(_squareName(ti));
        }
      }
      // en passant
      if (_enPassantTarget != null) {
        final epi = _squareIndex(_enPassantTarget!);
        if (epi == ti) targets.add(_squareName(ti));
      }
    }
    return targets;
  }

  List<String> _castlingRawTargets(int sq) {
    final targets = <String>[];
    final isWhite = _isWhitePiece(_board[sq]);
    final kingRow = isWhite ? 7 : 0;
    if (sq != kingRow * 8 + 4) return [];
    if (_isSquareAttacked(sq, !isWhite)) return [];

    // king-side
    if (_castlingRights[isWhite ? 0 : 2] == 1) {
      if (_board[kingRow * 8 + 5] == '.' && _board[kingRow * 8 + 6] == '.') {
        if (!_isSquareAttacked(kingRow * 8 + 5, !isWhite) && !_isSquareAttacked(kingRow * 8 + 6, !isWhite)) {
          targets.add('${_squareName(kingRow * 8 + 6)}=O-O');
        }
      }
    }
    // queen-side
    if (_castlingRights[isWhite ? 1 : 3] == 1) {
      if (_board[kingRow * 8 + 3] == '.' && _board[kingRow * 8 + 2] == '.' && _board[kingRow * 8 + 1] == '.') {
        if (!_isSquareAttacked(kingRow * 8 + 3, !isWhite) && !_isSquareAttacked(kingRow * 8 + 2, !isWhite)) {
          targets.add('${_squareName(kingRow * 8 + 2)}=O-O-O');
        }
      }
    }
    return targets;
  }

  // ---------- الحركات القانونية (بعد تصفية الحركات التي تترك الملك تحت الهجوم) ----------
  List<String> _legalTargetsFrom(int sq) {
    final p = _board[sq];
    if (p == '.' || !_isOwn(p, _whiteToMove)) return [];
    final raw = _rawTargets(sq);
    final legal = <String>[];
    for (final t in raw) {
      final isCastling = t.contains('=O-');
      final destName = isCastling ? t.split('=').first : t.replaceAll(RegExp(r'[qrbn]=?$'), '');
      final destIdx = _squareIndex(destName);
      if (_tryApply(sq, destIdx)) {
        legal.add(t);
      }
    }
    return legal;
  }

  // تجربة حركة والتحقق من أن الملك ليس تحت هجوم بعدها (استعادة الحالة بعد ذلك)
  bool _tryApply(int from, int to) {
    final savedBoard = List<String>.from(_board);
    final savedEp = _enPassantTarget;
    final savedCastle = List<int>.from(_castlingRights);
    final savedHm = _halfmoveClock;
    final savedFm = _fullmoveNumber;
    final savedWtm = _whiteToMove; // اللاعب الذي يقوم بالحركة قبل التغيير

    _applyInternal(from, to);
    // بعد _applyInternal، _whiteToMove هو الخصم، لذا اللاعب الذي قام بالحركة هو !_whiteToMove
    final mover = !_whiteToMove;
    final kingIdx = _findKing(mover);
    final safe = !_isSquareAttacked(kingIdx, !mover); // !mover هو الخصم الذي يهاجم

    _board = savedBoard;
    _enPassantTarget = savedEp;
    _castlingRights.clear(); _castlingRights.addAll(savedCastle);
    _halfmoveClock = savedHm;
    _fullmoveNumber = savedFm;
    _whiteToMove = savedWtm;
    return safe;
  }

  // ---------- تطبيق الحركة على اللوحة (تغيير الحالة الفعلية) ----------
  void _applyInternal(int from, int to) {
    final piece = _board[from];
    final lower = piece.toLowerCase();
    final isWhite = _isWhitePiece(piece);
    final captured = _board[to];

    // حقوق القفل
    if (lower == 'k') {
      _castlingRights[isWhite ? 0 : 1] = 0;
      _castlingRights[isWhite ? 2 : 3] = 0;
    } else if (lower == 'r') {
      if (from == 0) _castlingRights[1] = 0;
      if (from == 7) _castlingRights[0] = 0;
      if (from == 56) _castlingRights[3] = 0;
      if (from == 63) _castlingRights[2] = 0;
    }

    _board[to] = piece;
    _board[from] = '.';

    // castling — تحريك البرج
    if (lower == 'k') {
      final df = (to % 8) - (from % 8);
      if (df == 2) { // king-side
        _board[from + 1] = _board[from + 3];
        _board[from + 3] = '.';
      } else if (df == -2) { // queen-side
        _board[from - 1] = _board[from - 4];
        _board[from - 4] = '.';
      }
    }

    // en passant — إزالة البيادق المأكول
    if (lower == 'p' && _enPassantTarget != null && to == _squareIndex(_enPassantTarget!)) {
      _board[to - (isWhite ? 8 : -8)] = '.';
    }

    // الترقي
    if (lower == 'p') {
      final pr = isWhite ? 0 : 7;
      if ((to ~/ 8) == pr) {
        _board[to] = 'Q';
      }
    }

    // en passant target
    _enPassantTarget = null;
    if (lower == 'p' && (to - from).abs() == 16) {
      _enPassantTarget = _squareName((from + to) ~/ 2);
    }

    // قاعدة الخمسين نقلة
    if (lower == 'p' || captured != '.') {
      _halfmoveClock = 0;
    } else {
      _halfmoveClock++;
    }
    if (!isWhite) _fullmoveNumber++;

    _whiteToMove = !_whiteToMove;
  }

  // ---------- واجهة تنفيذ الحركة ----------
  /// mueve على شكل "e2e4" أو "e7e8q" أو "O-O" أو "O-O-O"
  /// ترجع true إذا نُفذت، false إذا كانت غير صالحة.
  bool move(String moveStr) {
    // castling
    if (moveStr == 'O-O' || moveStr == 'O-O-O') {
      final ki = _findKing(_whiteToMove);
      final isWhite = _whiteToMove;
      final kr = isWhite ? 7 : 0;
      final to = moveStr == 'O-O' ? kr * 8 + 6 : kr * 8 + 2;
      final raw = _castlingRawTargets(ki);
      final wanted = '${_squareName(to)}=${moveStr == 'O-O' ? 'O-O' : 'O-O-O'}';
      if (!raw.contains(wanted)) return false;
      _applyInternal(ki, to);
      _moveHistory.add(moveStr);
      return true;
    }

    final regExp = RegExp(r'^([a-h][1-8])([a-h][1-8])([qrbn]?)$');
    final m = regExp.firstMatch(moveStr);
    if (m == null) return false;

    final from = _squareIndex(m.group(1)!);
    final to = _squareIndex(m.group(2)!);
    final promo = m.group(3) ?? '';

    final legal = _legalTargetsFrom(from);
    final dest = _squareName(to);
    // البحث في الحركات القانونية عن destination متطابق (مع أو بدون ترقِّي)
    final found = legal.any((l) {
      final clean = l.replaceAll(RegExp(r'=O-O.*$'), '').replaceAll(RegExp(r'[qrbn]=?$'), '');
      return clean == dest;
    });
    if (!found) return false;

    _applyInternal(from, to);
    _moveHistory.add(moveStr);
    return true;
  }

  // ---------- الحركات القانونية للمربع (للواجهة) ----------
  List<String> legalMovesForSquare(String square) {
    return _legalTargetsFrom(_squareIndex(square));
  }

  // ---------- نهاية اللعبة ----------
  bool _isCheckmate() {
    final ki = _findKing(_whiteToMove);
    if (!_isSquareAttacked(ki, !_whiteToMove)) return false;
    for (int i = 0; i < 64; i++) {
      final p = _board[i];
      if (p != '.' && _isOwn(p, _whiteToMove)) {
        if (_legalTargetsFrom(i).isNotEmpty) return false;
      }
    }
    return true;
  }

  bool _isStalemate() {
    final ki = _findKing(_whiteToMove);
    if (_isSquareAttacked(ki, !_whiteToMove)) return false;
    for (int i = 0; i < 64; i++) {
      final p = _board[i];
      if (p != '.' && _isOwn(p, _whiteToMove)) {
        if (_legalTargetsFrom(i).isNotEmpty) return false;
      }
    }
    return true;
  }

  bool _isInsufficientMaterial() {
    final pieces = _board.where((p) => p != '.').toList();
    if (pieces.length <= 2) return true;
    if (pieces.length == 3) {
      final minor = pieces.firstWhere((p) => p.toLowerCase() != 'k');
      return minor.toLowerCase() == 'b' || minor.toLowerCase() == 'n';
    }
    return false;
  }

  // ---------- serialization ----------
  Map<String, dynamic> toJson() => {
        'board': _board,
        'whiteToMove': _whiteToMove,
        'halfmoveClock': _halfmoveClock,
        'fullmoveNumber': _fullmoveNumber,
        'enPassantTarget': _enPassantTarget,
        'castlingRights': _castlingRights,
        'moveHistory': _moveHistory,
      };

  static ChessEngine fromJson(Map<String, dynamic> json) {
    final e = ChessEngine();
    e._board = List<String>.from(json['board']);
    e._whiteToMove = json['whiteToMove'] ?? true;
    e._halfmoveClock = json['halfmoveClock'] ?? 0;
    e._fullmoveNumber = json['fullmoveNumber'] ?? 1;
    e._enPassantTarget = json['enPassantTarget'];
    e._castlingRights.clear(); e._castlingRights.addAll(List<int>.from(json['castlingRights'] ?? [1, 1, 1, 1]));
    e._moveHistory.clear(); e._moveHistory.addAll(List<String>.from(json['moveHistory'] ?? []));
    return e;
  }

  String toFen() {
    final rows = <String>[];
    for (int r = 0; r < 8; r++) {
      int empty = 0;
      final buf = StringBuffer();
      for (int f = 0; f < 8; f++) {
        final p = _board[r * 8 + f];
        if (p == '.') {
          empty++;
        } else {
          if (empty > 0) { buf.write(empty); empty = 0; }
          buf.write(p);
        }
      }
      if (empty > 0) buf.write(empty);
      rows.add(buf.toString());
    }
    final castle = _castlingRights.asMap().entries.where((e) => e.value == 1).map((e) {
      switch (e.key) { case 0: return 'K'; case 1: return 'Q'; case 2: return 'k'; case 3: return 'q'; }
      return '';
    }).join();
    return [
      rows.join('/'),
      _whiteToMove ? 'w' : 'b',
      castle.isEmpty ? '-' : castle,
      _enPassantTarget ?? '-',
      _halfmoveClock.toString(),
      _fullmoveNumber.toString(),
    ].join(' ');
  }
}
