import 'dart:io';
import 'package:dio/dio.dart';

class WhisperService {
  final Dio _dio;
  static const _baseUrl = 'https://api.openai.com/v1/audio/transcriptions';

  WhisperService({required String apiKey})
      : _dio = Dio(BaseOptions(
          headers: {
            'Authorization': 'Bearer $apiKey',
          },
        ));

  Future<String> transcribe(String audioFilePath) async {
    final file = File(audioFilePath);
    if (!await file.exists()) {
      throw Exception('Audio file not found: $audioFilePath');
    }

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        audioFilePath,
        filename: 'audio.m4a',
      ),
      'model': 'whisper-1',
      'response_format': 'text',
    });

    final response = await _dio.post(
      _baseUrl,
      data: formData,
    );

    return response.data.toString().trim();
  }
}
