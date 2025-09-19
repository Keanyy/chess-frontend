import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:chess/chess.dart' as ch;
import '../game_provider.dart';

class ChessBoardWidget extends StatefulWidget {
  const ChessBoardWidget({super.key});

  @override
  State<ChessBoardWidget> createState() => _ChessBoardWidgetState();
}

class _ChessBoardWidgetState extends State<ChessBoardWidget> {
  String? _selectedSquare;
  final List<String> _columns = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'];

  @override
  Widget build(BuildContext context) {
    final gameProvider = context.watch<GameProvider>();
    final boardSize = math.min(MediaQuery.of(context).size.width, MediaQuery.of(context).size.height * 0.8);
    final squareSize = boardSize / 8;

    return Center(
      child: SizedBox(
        width: boardSize,
        height: boardSize,
        child: GestureDetector(
          onTapUp: (details) {
            final localPosition = details.localPosition;
            final col = (localPosition.dx / squareSize).floor();
            final row = 7 - (localPosition.dy / squareSize).floor();
            
            if (col >= 0 && col < 8 && row >= 0 && row < 8) {
              final squareName = '${_columns[col]}${row + 1}';
              print("Board tap detected at: $squareName (${localPosition.dx}, ${localPosition.dy})");
              _onSquareTapped(squareName);
            }
          },
          child: Stack(
            children: [
              GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8),
                itemBuilder: (context, index) {
                  final row = 7 - (index ~/ 8);
                  final col = index % 8;
                  final squareName = '${_columns[col]}${row + 1}';
                  final isLight = (row + col) % 2 == 0;
                  
                  return Container(
                    color: isLight ? const Color(0xFFF0D9B5) : const Color(0xFFB58863),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Son hamle vurgusu
                        _buildHighlight(squareName, gameProvider.gameState?['last_move'], const Color(0x96D4BCA6)),
                        // Seçili kare vurgusu
                         if (_selectedSquare == squareName)
                            Container(color: const Color(0xAAFFFF66)),
                        // Yasal hamle göstergesi - sadece seçili taş varsa göster
                        if (_selectedSquare != null && _selectedSquare != squareName && _isValidTarget(squareName))
                            _buildMoveIndicator(gameProvider.chess, squareName, squareSize),
                        // Taş
                        _buildPiece(gameProvider.chess, squareName),
                      ],
                    ),
                  );
                },
                itemCount: 64,
              ),
              // Ok çizimleri için CustomPaint
              if (gameProvider.gameState != null)
                  CustomPaint(
                      size: Size(boardSize, boardSize),
                      painter: ArrowPainter(
                          suggestionMove: gameProvider.gameState!['best_alternative_move'],
                          threatMove: gameProvider.gameState!['threat_move'],
                          squareSize: squareSize,
                      ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  void _onSquareTapped(String squareName) {
    print("=== SQUARE TAPPED: $squareName ===");
    
    final gameProvider = context.read<GameProvider>();
    final chess = gameProvider.chess;
    
    print("Chess null: ${chess == null}");
    print("Is loading: ${gameProvider.isLoading}");
    print("Game over: ${chess?.game_over ?? 'unknown'}");
    print("Current turn: ${chess?.turn ?? 'unknown'}");

    if (chess == null || gameProvider.isLoading || chess.game_over) {
      print("Returning early due to game state");
      return;
    }
    
    // Eğer bir taş seçiliyse
    if (_selectedSquare != null) {
      print("Previously selected square: $_selectedSquare");
      
      // Aynı kareye tıklandıysa seçimi kaldır
      if (_selectedSquare == squareName) {
        print("Same square clicked, deselecting");
        setState(() { _selectedSquare = null; });
        return;
      }
      
      // Yasal hamle kontrolü yapmadan direkt deneyelim
      print("Attempting move from $_selectedSquare to $squareName");
      gameProvider.handleMove(_selectedSquare!, squareName);
      setState(() { _selectedSquare = null; });
    } 
    // Yeni bir taşa tıklandıysa
    else {
      final piece = chess.get(squareName);
      print("Piece at $squareName: ${piece?.toString() ?? 'empty'}");
      print("Piece color: ${piece?.color ?? 'none'}");
      print("Current turn: ${chess.turn}");
      
      if (piece != null && piece.color == chess.turn) {
        print("Selecting piece at $squareName");
        setState(() { _selectedSquare = squareName; });
      } else {
        print("Cannot select piece (wrong color or empty square)");
      }
    }
    print("=== END SQUARE TAPPED ===\n");
  }

  Widget _buildMoveIndicator(ch.Chess? chess, String squareName, double squareSize) {
    final piece = chess?.get(squareName);
    
    if (piece != null) {
      // Rakip taşı varsa - dış çember göster
      return Center(
        child: Container(
          width: squareSize * 0.9,
          height: squareSize * 0.9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0x78829769),
              width: 6.0,
            ),
          ),
        ),
      );
    } else {
      // Boş kare - küçük daire göster
      return Center(
        child: Container(
          width: squareSize / 3,
          height: squareSize / 3,
          decoration: const BoxDecoration(
            color: Color(0x78829769),
            shape: BoxShape.circle,
          ),
        ),
      );
    }
  }

  bool _isValidTarget(String to) {
    if (_selectedSquare == null) return false;
    final chess = context.read<GameProvider>().chess;
    if (chess == null) return false;
    
    try {
      // Tüm yasal hamleleri al
      final moves = chess.moves({'verbose': true});
      
      // Seçili kareden gidebileceği yerleri kontrol et
      for (var move in moves) {
        if (move['from'] == _selectedSquare && move['to'] == to) {
          return true;
        }
      }
      
      return false;
    } catch (e) {
      print("Valid target check failed: $e");
      return false;
    }
  }

  bool _isLegalMove(String to) {
    if (_selectedSquare == null) return false;
    final chess = context.read<GameProvider>().chess;
    if (chess == null) return false;
    
    print("Checking legal move from $_selectedSquare to $to");
    
    // Tüm yasal hamleleri al ve kontrol et
    try {
      final moves = chess.moves({'verbose': true});
      print("All legal moves: $moves");
      
      for (var move in moves) {
        if (move['from'] == _selectedSquare && move['to'] == to) {
          print("Move from $_selectedSquare to $to is LEGAL");
          return true;
        }
      }
      
      print("Move from $_selectedSquare to $to is NOT LEGAL");
      return false;
    } catch (e) {
      print("Legal move check failed: $e");
      return false;
    }
  }
  
  Widget _buildHighlight(String squareName, String? lastMoveUci, Color color) {
    if (lastMoveUci == null || lastMoveUci.length < 4) return const SizedBox.shrink();
    if (squareName == lastMoveUci.substring(0, 2) || squareName == lastMoveUci.substring(2, 4)) {
      return Container(color: color);
    }
    return const SizedBox.shrink();
  }

  Widget _buildPiece(ch.Chess? chess, String squareName) {
    final piece = chess?.get(squareName);
    if (piece == null) {
      return const SizedBox.shrink();
    }

    final pieceImage = '${piece.color.name[0]}${piece.type.name.toUpperCase()}.png';
    final assetPath = 'assets/pieces/$pieceImage';
    
    // Debug için
    print("Loading piece image: $assetPath");
    
    return Image.asset(
      assetPath,
      errorBuilder: (context, error, stackTrace) {
        print("Error loading image: $assetPath - $error");
        // Hata durumunda basit metin göster
        return Center(
          child: Text(
            piece.type.name[0].toUpperCase(),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: piece.color == ch.Color.WHITE ? Colors.white : Colors.black,
            ),
          ),
        );
      },
    );
  }
}

// Okları çizmek için yardımcı class
class ArrowPainter extends CustomPainter {
    final String? suggestionMove;
    final String? threatMove;
    final double squareSize;

    ArrowPainter({required this.suggestionMove, required this.threatMove, required this.squareSize});

    @override
    void paint(Canvas canvas, Size size) {
        if(suggestionMove != null && suggestionMove!.length >= 4) {
            _drawArrow(canvas, suggestionMove!, const Color(0xFF66B2FF), 7.0);
        }
        if(threatMove != null && threatMove!.length >= 4) {
            _drawArrow(canvas, threatMove!, const Color(0xFFFF5050), 7.0);
        }
    }
    
    void _drawArrow(Canvas canvas, String moveUci, Color color, double strokeWidth) {
        final from = _getSquareCenter(moveUci.substring(0,2));
        final to = _getSquareCenter(moveUci.substring(2,4));

        final paint = Paint()
            ..color = color
            ..strokeWidth = strokeWidth
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round;

        canvas.drawLine(from, to, paint);

        // Ok ucu
        final Path path = Path();
        final double angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
        const double arrowSize = 20;
        
        path.moveTo(to.dx - arrowSize * math.cos(angle - math.pi / 6), to.dy - arrowSize * math.sin(angle - math.pi / 6));
        path.lineTo(to.dx, to.dy);
        path.lineTo(to.dx - arrowSize * math.cos(angle + math.pi / 6), to.dy - arrowSize * math.sin(angle + math.pi / 6));
        
        canvas.drawPath(path, paint..style = PaintingStyle.stroke);
    }
    
    Offset _getSquareCenter(String squareName) {
        final col = squareName.codeUnitAt(0) - 'a'.codeUnitAt(0);
        final row = 7 - (int.parse(squareName.substring(1)) - 1);
        return Offset(col * squareSize + squareSize / 2, row * squareSize + squareSize / 2);
    }

    @override
    bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}