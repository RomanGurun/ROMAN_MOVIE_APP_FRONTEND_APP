import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_vibrate_ohos/flutter_vibrate_ohos.dart';
import 'package:hexcolor/hexcolor.dart';
import 'package:lottie/lottie.dart';
import 'package:sizer/sizer.dart';
import 'package:antdesign_icons/antdesign_icons.dart';

import '../../../../Util/GreenSnackbar.dart';
import '../../../../api/api.dart';
import '../../../../main.dart';
import 'ScoreService.dart';

class Recommendations extends StatefulWidget {
  final String? uid;
  final String? movie_name;

  Recommendations({
    Key? key,
    this.uid,
    this.movie_name,
  }) : super(key: key);

  @override
  _RecommendationsState createState() => _RecommendationsState();
}

class _RecommendationsState extends State<Recommendations> {
  late final String uid;
  List recommend = [];
  Map<String, SimilarityData> movieScores = {};

  @override
  void initState() {
    super.initState();
    uid = widget.uid ?? FirebaseAuth.instance.currentUser!.uid;
    _fetchRecommendations();
  }

  Future<void> _fetchRecommendations() async {
    try {
      final response = await Dio().get("${Api.baseUrl}send/${widget.movie_name ?? ''}/$uid");
      if (mounted) {
        setState(() {
          recommend = response.data;
        });
      }
    } catch (e) {
      print("Error fetching recommendations: $e");
    }
  }

  // Save recommended movies and their images locally (shared preferences)
  void storeData(String name, String url) async {
    List<String> recommendedMovieImages =
        preferences.getStringList('recommendedMovieImages') ?? [];
    if (!recommendedMovieImages.contains(url)) {
      recommendedMovieImages.add(url);
      await preferences.setStringList("recommendedMovieImages", recommendedMovieImages);
    }

    List<String> recommendedMovieTitles =
        preferences.getStringList('recommendedMovieTitles') ?? [];
    if (!recommendedMovieTitles.contains(name)) {
      recommendedMovieTitles.add(name);
      await preferences.setStringList("recommendedMovieTitles", recommendedMovieTitles);
    }
  }

  // Fetch similarity scores for movie pairs (input movie vs recommended movie)
  void fetchScoreForMovie(String movie1, String movie2) {
    if (movieScores.containsKey(movie2)) return;

    final scoreService = ScoreService();
    scoreService.getMovieScore(movie1, movie2).then((SimilarityData response) {
      if (!mounted) return;
      setState(() {
        movieScores[movie2] = response;
      });
    }).catchError((error) {
      print('Error fetching movie score for $movie2: $error');
      if (!mounted) return;
      setState(() {
        movieScores[movie2] = SimilarityData(cosineSimilarity: 0.0, euclideanDistance: 0.0, manhattanDistance: 0.0);
      });
    });
  }

  Widget _loadingAnimation() {
    return Center(
      child: Container(
        height: 30.h,
        width: 80.w,
        child: Lottie.asset("assets/images/analysing.json"),
      ),
    );
  }

  Widget _buildMovieList() {
    if (recommend.isEmpty) {
      return _loadingAnimation();
    }

    return Container(
      color: Colors.black,
      margin: const EdgeInsets.only(top: 0),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: recommend.length > 5 ? 5 : recommend.length,
        itemBuilder: (BuildContext context, int index) {
          final movie = recommend[index];
          final movieTitle = movie["title"] ?? '';

          // Fetch similarity scores for this movie pair
          fetchScoreForMovie(widget.movie_name ?? '', movieTitle);

          final scores = movieScores[movieTitle] ??
              SimilarityData(cosineSimilarity: 0.0, euclideanDistance: 0.0, manhattanDistance: 0.0);

          return ListTile(
            leading: FadeInImage.assetNetwork(
              placeholder: "assets/images/loading.png",
              image: "https://image.tmdb.org/t/p/w780${movie['poster_path'] ?? ''}",
              fit: BoxFit.cover,
            ),
            title: Text(movieTitle, style: TextStyle(color: Colors.white)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Rating: ${movie["vote_average"]}', style: TextStyle(color: Colors.white)),
                Text('Cosine Similarity: ${scores.cosineSimilarity.toStringAsFixed(3)}', style: TextStyle(color: Colors.white)),
                Text('Euclidean Distance: ${scores.euclideanDistance.toStringAsFixed(3)}', style: TextStyle(color: Colors.white)),
                Text('Manhattan Distance: ${scores.manhattanDistance.toStringAsFixed(3)}', style: TextStyle(color: Colors.white)),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: double.infinity,
      width: double.infinity,
      child: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              margin: EdgeInsets.only(
                top: 2.h,
                left: 2.w,
                right: 2.w,
              ),
              child: Text(
                "Recommendations Based on  Model",
                style: TextStyle(
                  color: HexColor("#7220C9"),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
            recommend.isNotEmpty
                ? InkWell(
              onTap: () {
                if (recommend.length >= 2) {
                  var _type = FeedbackType.success;
                  Vibrate.feedback(_type);
                  storeData(
                      recommend[0]["original_title"].toString(),
                      "https://image.tmdb.org/t/p/w780" +
                          recommend[0]["poster_path"].toString());
                  storeData(
                      recommend[1]["original_title"].toString(),
                      "https://image.tmdb.org/t/p/w780" +
                          recommend[1]["poster_path"].toString());

                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: Colors.transparent,
                    elevation: 5,
                    content: GreenSnackbar(
                      title: "Recommendations are sent to your watchlist",
                      message: ':)',
                    ),
                  ));
                }
              },
              child: Container(
                margin: const EdgeInsets.all(5),
                width: 80.w,
                height: 4.h,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: Colors.blueGrey),
                child: Row(
                  children: [
                    Container(
                        padding: const EdgeInsets.only(bottom: 4, left: 10),
                        child: const Icon(AntIcons.likeOutlined,
                            size: 22, color: Colors.white)),
                    Container(
                      padding:
                      const EdgeInsets.only(bottom: 4, left: 5, top: 2),
                      child: const Text(
                        "Like these for watchlist?",
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            )
                : SizedBox(),
            recommend.isNotEmpty ? _buildMovieList() : _loadingAnimation(),
          ],
        ),
      ),
    );
  }
}
