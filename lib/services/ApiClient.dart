import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiClient {
  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl:
          dotenv.env['BASE_URL'] ??
          "http://localhost:3000/v1/api", // change this to your backend URL
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {"Content-Type": "application/json"},
    ),
  );

  static Dio get dio => _dio;
}
