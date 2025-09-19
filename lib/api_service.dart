import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // Replit'te "Open in new tab" butonuna bastığınızda açılan URL
  //final String _baseUrl = "https://40da9f48-cbd5-4f6c-9814-66924a457522-00-2q8zsfwirec1z.pike.replit.dev"; // Replit URL'iniz
  final String _baseUrl = "https://keanyy.pythonanywhere.com";

  Future<Map<String, dynamic>> newGame() async {
    try {
      final response = await http.post(Uri.parse('$_baseUrl/new_game'));
      if (response.statusCode == 200) {
        return json.decode(utf8.decode(response.bodyBytes));
      } else {
        print('New game error: ${response.statusCode} - ${response.body}');
        throw Exception('Yeni oyun başlatılamadı. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('New game exception: $e');
      throw Exception('Sunucuya bağlanılamadı: $e');
    }
  }

  Future<Map<String, dynamic>> makeMove(String moveUci) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/make_move'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'move': moveUci}),
      );
      if (response.statusCode == 200) {
        return json.decode(utf8.decode(response.bodyBytes));
      } else {
        print('Make move error: ${response.statusCode} - ${response.body}');
        throw Exception('Hamle yapılamadı. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('Make move exception: $e');
      throw Exception('Hamle gönderilemedi: $e');
    }
  }
  
  Future<Map<String, dynamic>> changeSettings(int difficultyIndex, int tutorModeIndex) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/change_settings'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'difficulty_index': difficultyIndex,
          'tutor_mode_index': tutorModeIndex,
        }),
      );
      if (response.statusCode == 200) {
        return json.decode(utf8.decode(response.bodyBytes));
      } else {
        print('Change settings error: ${response.statusCode} - ${response.body}');
        throw Exception('Ayarlar değiştirilemedi. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('Change settings exception: $e');
      throw Exception('Ayarlar gönderilemedi: $e');
    }
  }
}