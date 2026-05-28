import '../services/plan_service.dart';
import '../utils/app_utils.dart';

class PlanRepository {
  final PlanService _planService;

  PlanRepository({PlanService? planService})
      : _planService = planService ?? PlanService();

  Future<List<Map<String, dynamic>>> getHistory(String email) {
    return _planService.getHistory(email);
  }

  Future<double> calculateAverage(
    String metric, {
    required String email,
  }) async {
    final history = await getHistory(email);
    if (history.isEmpty) return 0;

    final values = history
        .map((item) => AppUtils.asDouble(item[metric]))
        .where((value) => value > 0);

    final total = values.fold<double>(0, (sum, value) => sum + value);
    return total == 0 ? 0 : total / values.length;
  }
}
