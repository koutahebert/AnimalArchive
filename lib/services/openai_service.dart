import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/animal_model.dart';

class OpenAIService {
  // TODO: Replace with your actual OpenAI API key
  static const String _apiKey = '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';
  static const String _apiUrl = 'https://api.openai.com/v1/chat/completions';

  /// Identifies an animal from an image using OpenAI Vision API
  /// Returns an AnimalDescription with all the details
  /// Throws an exception if the API call fails
  Future<AnimalDescription> identifyAnimal(File imageFile) async {
    try {
      // Convert image to base64
      final imageBytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(imageBytes);

      // Prepare the API request using stored prompt
      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-4o-mini',
          'messages': [
            {
              'role': 'system',
              'content': 'You are an expert zoologist. Identify the animal in the image and return ONLY valid JSON in this exact format: {"animal_name": "Common English name", "animal_description": "2-3 sentences about physical characteristics, habitat, and behavior", "animal_rarity": 7, "size_meters": 3.3, "type": "mammal", "location_continents": ["Africa", "Asia"]}. For animal_rarity, rate 1-10 where 1=very common, 10=extremely rare/endangered. For size_meters, use average adult size in meters (height for land animals, length for aquatic). For type, choose from: mammal, bird, reptile, amphibian, fish, insect, invertebrate. For location_continents, list all continents where naturally found.'
            },
            {
              'role': 'user',
              'content': [
                {
                  'type': 'image_url',
                  'image_url': {
                    'url': 'data:image/jpeg;base64,$base64Image',
                  }
                }
              ]
            }
          ],
          'max_tokens': 4096,
          'response_format': {'type': 'json_object'},
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        final content = responseData['choices'][0]['message']['content'] as String;
        
        // Parse the JSON response
        final animalJson = jsonDecode(content.trim()) as Map<String, dynamic>;
        
        debugPrint('✅ OpenAI identified animal: ${animalJson['animal_name']}');
        
        return AnimalDescription.fromJson(animalJson);
      } else {
        final errorBody = response.body;
        debugPrint('❌ OpenAI API error: ${response.statusCode} - $errorBody');
        throw Exception('Failed to identify animal: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ Error identifying animal: $e');
      rethrow;
    }
  }

  /// Test if the API key is configured correctly
  Future<bool> testConnection() async {
    try {
      final response = await http.get(
        Uri.parse('https://api.openai.com/v1/models'),
        headers: {
          'Authorization': 'Bearer $_apiKey',
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('❌ OpenAI connection test failed: $e');
      return false;
    }
  }
}

