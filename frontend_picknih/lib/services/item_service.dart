import 'api_service.dart';
import '../models/item_model.dart';

class ItemService {
  static Future<List<ItemModel>> getItems({
    DateTime? start,
    DateTime? end,
  }) async {
    final query = start == null || end == null
        ? ''
        : '?rental_start=${_dateForApi(start)}&rental_end=${_dateForApi(end)}';
    final response = await ApiService.get('/items$query');

    final data = response['data'] as List<dynamic>;

    return data.map((item) => ItemModel.fromJson(item)).toList();
  }

  static String _dateForApi(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
