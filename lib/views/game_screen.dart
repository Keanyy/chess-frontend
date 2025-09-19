import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../game_provider.dart';
import 'chess_board.dart';

class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("METE'nin Satranç Akademisi"),
        backgroundColor: Colors.black54,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<GameProvider>().startNewGame(),
            tooltip: 'Yeni Oyun',
          ),
        ],
      ),
      body: Consumer<GameProvider>(
        builder: (context, game, child) {
          if (game.isLoading && game.gameState == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (game.gameState == null) {
            return const Center(child: Text("Oyun yüklenemedi. Backend sunucusunun çalıştığından emin olun."));
          }

          return LayoutBuilder(builder: (context, constraints) {
            // Ekran genişliğine göre responsive tasarım
            bool isWide = constraints.maxWidth > 800;
            return Flex(
              direction: isWide ? Axis.horizontal : Axis.vertical,
              children: [
                const ChessBoardWidget(),
                Expanded(child: InfoPanel()),
              ],
            );
          });
        },
      ),
    );
  }
}

class InfoPanel extends StatelessWidget {
  const InfoPanel({super.key});

  Color _getFeedbackColor(String? colorString) {
    switch (colorString) {
      case 'EXCELLENT_MOVE_COLOR': return const Color(0xFF66FF66);
      case 'GOOD_MOVE_COLOR': return const Color(0xFF99CC99);
      case 'INACCURACY_COLOR': return const Color(0xFFFFFF99);
      case 'MISTAKE_COLOR': return const Color(0xFFFF9933);
      case 'BLUNDER_COLOR': return const Color(0xFFFF6666);
      case 'COLOR_TITLE': return const Color(0xFFFFCC66);
      default: return const Color(0xFFE6E6E6);
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final state = game.gameState!;
    final pendingMove = game.gameState?['best_alternative_move'] != null;

    return Container(
      padding: const EdgeInsets.all(16.0),
      child: Stack(
        children: [
          ListView(
            children: [
              const Text(
                "METE'nin Satranç Akademisi",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFFFFCC66)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              
              ElevatedButton(
                onPressed: () => game.changeTutorMode(),
                child: Text("Mod: ${state['tutor_mode'] ?? 'Bilinmiyor'} (Değiştir)"),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () => game.changeDifficulty(),
                child: Text("Zorluk: ${state['difficulty'] ?? 'Bilinmiyor'} (Değiştir)"),
              ),
              const SizedBox(height: 20),
              const Divider(color: Color(0xFFFFCC66), thickness: 1),
              const SizedBox(height: 10),
              const Text(
                "Öğretmenin Yorumu:",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFFFCC66)),
              ),
              const SizedBox(height: 10),
              Text(
                (state['is_game_over'] == true) ? 
                  (state['game_result'] ?? 'Oyun bitti') : 
                  (state['feedback_text'] ?? 'Hamle yapın'),
                style: TextStyle(
                  fontSize: 16,
                  color: _getFeedbackColor(state['feedback_color']),
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 80), // Buton için boşluk
            ],
          ),
          if (pendingMove)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Column(
                children: [
                   Text("Kötü bir hamle yapmak üzeresin!", style: TextStyle(color: _getFeedbackColor("BLUNDER_COLOR"))),
                   const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                        onPressed: () => game.confirmPendingMove(),
                        child: const Text("Yine de Oyna"),
                      ),
                      ElevatedButton(
                         style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () => game.cancelPendingMove(),
                        child: const Text("Vazgeç"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
             if (game.isLoading)
              const Positioned.fill(
                child: Center(child: CircularProgressIndicator()),
              ),
        ],
      ),
    );
  }
}