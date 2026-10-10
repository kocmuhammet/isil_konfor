class Weather {
  final double temperature;
  final double feelsLike;
  final String description;
  final int humidity;
  final double windSpeed;

  Weather({
    required this.temperature,
    required this.feelsLike,
    required this.description,
    required this.humidity,
    required this.windSpeed,
  });

  // İnternetten gelen JSON'u Dart objesine çeviren fabrika (factory) metodumuz
  factory Weather.fromJson(Map<String, dynamic> json) {
    return Weather(
      temperature: json['main']['temp'].toDouble(),
      feelsLike: json['main']['feels_like'].toDouble(),
      // İlk harfi büyük yapmak için ufak bir eklenti yapıyoruz
      description: _capitalize(json['weather'][0]['description']),
      humidity: json['main']['humidity'],
      windSpeed: json['wind']['speed'].toDouble(),
    );
  }

  static String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}
