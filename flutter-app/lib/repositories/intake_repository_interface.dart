import 'dart:io';

import 'package:read_the_label/models/food_analysis_response.dart';
import 'package:read_the_label/models/product_analysis_response.dart';
import 'package:read_the_label/models/save_intake_output.dart';
import 'package:read_the_label/models/user_intake_output.dart';

abstract class IntakeRepositoryInterface {
  Future<SaveIntakeOutput> saveScannedFood(String userId, File? frontImage,
      String sourceOfIntake, FoodAnalysisResponse? foodAnalysis,
      {DateTime? createdAt});

  Future<SaveIntakeOutput> saveScannedLabel(String userId, File? frontImage,
      String sourceOfIntake, ProductAnalysisResponse? productAnalysis,
      {DateTime? createdAt});

  Future<UserIntakeOutput> getDailyIntake(String userId, DateTime fromDate, DateTime toDate);

  Future<FoodAnalysisResponse> getIntakeDetails(
      String userId, int dailyIntakeId);

  Future<bool> deleteIntake(String userId, int dailyIntakeId);

  Future<int> getWaterIntake(String userId, DateTime date);

  Future<void> saveWaterIntake(String userId, DateTime date, int waterMl);
}
