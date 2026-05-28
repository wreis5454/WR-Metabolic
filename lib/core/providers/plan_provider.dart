import 'package:flutter/foundation.dart';

import '../../models/plano_emagrecimento.dart';
import '../services/plan_service.dart';

class PlanProvider extends ChangeNotifier {
  final PlanService _planService;

  List<Map<String, dynamic>> _history = [];
  PlanoEmagrecimento? _currentPlan;
  bool _loading = false;
  String? _errorMessage;
  String _message = '';

  PlanProvider({required PlanService planService}) : _planService = planService;

  List<Map<String, dynamic>> get history => List.unmodifiable(_history);
  PlanoEmagrecimento? get currentPlan => _currentPlan;
  bool get loading => _loading;
  String? get errorMessage => _errorMessage;
  String get message => _message;

  void _updateState({
    bool? loading,
    String? errorMessage,
    bool clearError = false,
  }) {
    _loading = loading ?? _loading;
    if (clearError) {
      _errorMessage = null;
    } else if (errorMessage != null) {
      _errorMessage = errorMessage;
    }
    notifyListeners();
  }

  void setCurrentPlan(PlanoEmagrecimento plan) {
    _currentPlan = plan;
    notifyListeners();
  }

  void setMessage(String value) {
    _message = value;
    notifyListeners();
  }

  Future<void> loadHistory(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty) {
      _history = [];
      _updateState(errorMessage: 'Usuario nao identificado.');
      return;
    }

    _updateState(loading: true, clearError: true);

    try {
      _history = await _planService.getHistory(normalizedEmail);
    } on PlanServiceException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Nao foi possivel carregar os dados.';
    } finally {
      _updateState(loading: false);
    }
  }

  Future<bool> savePlan({
    required String email,
    required double peso,
    required double altura,
    required int idade,
    required String genero,
    required double fatorAtividade,
    required PlanoEmagrecimento plano,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty) return false;

    try {
      await _planService.saveWeeklyPlan(
        email: normalizedEmail,
        peso: peso,
        altura: altura,
        idade: idade,
        genero: genero,
        fatorAtividade: fatorAtividade,
        plano: plano,
      );
      _currentPlan = plano;
      return true;
    } on PlanServiceException catch (error) {
      _updateState(errorMessage: error.message);
      return false;
    } catch (_) {
      _updateState(errorMessage: 'Nao foi possivel salvar o plano.');
      return false;
    }
  }

  Future<bool> updatePlan({
    required int id,
    required String email,
    required double peso,
    required double altura,
    required int idade,
    required String genero,
    required double fatorAtividade,
    required PlanoEmagrecimento plano,
    bool reloadHistory = true,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (id <= 0 || normalizedEmail.isEmpty) return false;

    try {
      await _planService.updateHistoryItem(
        id: id,
        email: normalizedEmail,
        peso: peso,
        altura: altura,
        idade: idade,
        genero: genero,
        fatorAtividade: fatorAtividade,
        plano: plano,
      );
      if (reloadHistory) {
        await loadHistory(normalizedEmail);
      }
      return true;
    } on PlanServiceException catch (error) {
      _updateState(errorMessage: error.message);
      return false;
    } catch (_) {
      _updateState(errorMessage: 'Nao foi possivel atualizar o plano.');
      return false;
    }
  }

  Future<bool> deletePlan({
    required int id,
    required String email,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (id <= 0 || normalizedEmail.isEmpty) return false;

    try {
      await _planService.deleteHistoryItem(id: id, email: normalizedEmail);
      await loadHistory(normalizedEmail);
      return true;
    } on PlanServiceException catch (error) {
      _updateState(errorMessage: error.message);
      return false;
    } catch (_) {
      _updateState(errorMessage: 'Nao foi possivel excluir o plano.');
      return false;
    }
  }

  double asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  double averageMetric(String key) {
    if (_history.isEmpty) return 0;
    final values = _history
        .map((item) => asDouble(item[key]))
        .where((value) => value > 0)
        .toList();
    if (values.isEmpty) return 0;
    return values.fold<double>(0, (sum, value) => sum + value) / values.length;
  }
}
