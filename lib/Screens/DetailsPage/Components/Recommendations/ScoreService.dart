
import 'package:dio/dio.dart';
import '../../../../api/api.dart';
class SimilarityData {
  final double cosineSimilarity;
  final double euclideanDistance;
  final double manhattanDistance;

  SimilarityData({
    required this.cosineSimilarity,
    required this.euclideanDistance,
    required this.manhattanDistance,
  });

  factory SimilarityData.fromJson(Map<String, dynamic> json) {
    return SimilarityData(
      cosineSimilarity: (json['cosineSimilarity'] ?? 0.0).toDouble(),
      euclideanDistance: (json['euclideanDistance'] ?? 0.0).toDouble(),
      manhattanDistance: (json['manhattanDistance'] ?? 0.0).toDouble(),
    );
  }
}

class ScoreService {
  final Dio _dio = Dio(BaseOptions(
    receiveTimeout: const Duration(seconds: 5),
    sendTimeout: const Duration(seconds: 5),
  ));

  Future<SimilarityData> getMovieScore(String movieName1, String movieName2) async {
    try {
      final encodedMovieName1 = Uri.encodeComponent(movieName1);
      final encodedMovieName2 = Uri.encodeComponent(movieName2);

      final url = "${Api.baseUrl}score/$encodedMovieName1/$encodedMovieName2/";

      final response = await _dio.get(
        url,
        options: Options(responseType: ResponseType.json),
      );

      if (response.statusCode == 200) {
        return SimilarityData.fromJson(response.data);
      } else {
        throw Exception('Failed with status code: ${response.statusCode}');
      }
    } catch (error) {
      print("Error fetching score for $movieName1 & $movieName2: $error");
      return SimilarityData(
        cosineSimilarity: 0.0,
        euclideanDistance: 0.0,
        manhattanDistance: 0.0,
      );
    }
  }
}












