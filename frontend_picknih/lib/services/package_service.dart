import '../models/package_model.dart';
import 'api_service.dart';

class PackageService {
  static Future<List<PackageModel>> getPackages({
    DateTime? start,
    DateTime? end,
  }) async {
    final query = start == null || end == null
        ? ''
        : '?rental_start=${_dateForApi(start)}&rental_end=${_dateForApi(end)}';
    final response = await ApiService.get('/packages$query');
    final data = response['data'] as List<dynamic>;
    return data
        .map(
          (package) => PackageModel.fromJson(package as Map<String, dynamic>),
        )
        .toList();
  }

  static Future<PackageModel> getPackageById(
    int id, {
    DateTime? start,
    DateTime? end,
  }) async {
    final query = start == null || end == null
        ? ''
        : '?rental_start=${_dateForApi(start)}&rental_end=${_dateForApi(end)}';
    final response = await ApiService.get('/packages/$id$query');
    return PackageModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  static String _dateForApi(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
