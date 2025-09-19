import 'package:flutter/material.dart';
import 'package:chess/chess.dart' as ch;
import 'api_service.dart';

class GameProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  Map<String, dynamic>? _gameState;
  Map<String, dynamic>? get gameState => _gameState;
  
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  ch.Chess? _chess;
  ch.Chess? get chess => _chess;

  String? _pendingMoveUci;

  GameProvider() {
    startNewGame();
  }

  Future<void> startNewGame() async {
    _setLoading(true);
    try {
      _gameState = await _apiService.newGame();
      _updateChessInstance();
    } catch (e) {
      print("Error starting new game: $e");
      // Hata yönetimi
    }
    _setLoading(false);
  }

  Future<void> handleMove(String from, String to) async {
    print("GameProvider handling move: $from -> $to");
    
    String moveUci = '$from$to';
    
    // Piyon terfisi için basit bir kontrol
    ch.Piece? piece = _chess?.get(from);
    if (piece?.type == ch.PieceType.PAWN) {
        final rank = to.substring(1);
        if((piece?.color == ch.Color.WHITE && rank == '8') || (piece?.color == ch.Color.BLACK && rank == '1')) {
            moveUci += 'q'; // Otomatik olarak vezire terfi et
        }
    }
    
    print("Sending move to API: $moveUci");
    
    _setLoading(true);
    try {
      final response = await _apiService.makeMove(moveUci);
      print("API response: $response");
      
      if (response['status'] == 'confirmation_required') {
        _pendingMoveUci = moveUci;
        _updateGameState(response['game_state']);
      } else if(response['status'] == 'rejected') {
        _pendingMoveUci = null;
        _updateGameState(response['game_state']);
      } else { // accepted
        _pendingMoveUci = null;
        _updateGameState(response['game_state']);
      }
    } catch (e) {
      print("Error making move: $e");
    }
    _setLoading(false);
  }

  Future<void> confirmPendingMove() async {
    if (_pendingMoveUci == null) return;
    String move = _pendingMoveUci!;
    
    print("Confirming pending move: $move");
    
    _setLoading(true);
    try {
      // Onaylanmış hamleyi backend'e gönder
      final response = await _apiService.makeMove('${move}_confirmed');
      print("Confirmation response: $response");
      
      if (response['status'] == 'accepted') {
        _pendingMoveUci = null;
        _updateGameState(response['game_state']);
      } else {
        print("Move confirmation failed: ${response['status']}");
        // Hata durumunda da pending move'u temizle
        _pendingMoveUci = null;
      }
    } catch (e) {
      print("Error confirming move: $e");
      _pendingMoveUci = null;
    }
    _setLoading(false);
  }
  
  void cancelPendingMove(){
    _pendingMoveUci = null;
    if (_gameState != null) {
      _gameState!['feedback_text'] = "Hamleni yap. Taş seçmek için üzerine tıkla.";
      _gameState!['feedback_color'] = "COLOR_INFO_TEXT";
      _gameState!['best_alternative_move'] = null;
      _gameState!['threat_move'] = null;
    }
    notifyListeners();
  }
  
  Future<void> changeDifficulty() async {
    if (_gameState == null) return;
    int currentDiff = _gameState!['difficulty_index'];
    int nextDiff = (currentDiff + 1) % 4; // 4 zorluk seviyesi var
    
    int currentMode = _gameState!['tutor_mode_index'];

    _setLoading(true);
     try {
       _updateGameState(await _apiService.changeSettings(nextDiff, currentMode));
    } catch (e) {
      print("Error changing difficulty: $e");
    }
    _setLoading(false);
  }

  Future<void> changeTutorMode() async {
    if (_gameState == null) return;
    int currentMode = _gameState!['tutor_mode_index'];
    int nextMode = (currentMode + 1) % 2; // 2 mod var

    int currentDiff = _gameState!['difficulty_index'];

    _setLoading(true);
     try {
       _updateGameState(await _apiService.changeSettings(currentDiff, nextMode));
    } catch (e) {
      print("Error changing tutor mode: $e");
    }
    _setLoading(false);
  }

  void _updateGameState(Map<String, dynamic> newState) {
    print("Updating game state: $newState");
    _gameState = newState;
    _updateChessInstance();
    notifyListeners();
  }

  void _updateChessInstance() {
    if (_gameState != null && _gameState!['fen'] != null) {
      print("Updating chess with FEN: ${_gameState!['fen']}");
      try {
        _chess = ch.Chess.fromFEN(_gameState!['fen']);
        print("Chess updated successfully: ${_chess != null}");
        print("Current turn: ${_chess?.turn}");
      } catch (e) {
        print("Error updating chess instance: $e");
      }
    }
  }
  
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}