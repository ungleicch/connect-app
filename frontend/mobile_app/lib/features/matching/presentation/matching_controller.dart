import 'package:flutter/foundation.dart';

import '../data/matching_repository.dart';
import '../domain/match_models.dart';

class MatchingController extends ChangeNotifier {
  MatchingController({
    required MatchingRepository repository,
    required this.userId,
    DateTime Function()? clock,
  })  : _repository = repository,
        _clock = clock ?? DateTime.now;

  final MatchingRepository _repository;
  final String userId;
  final DateTime Function() _clock;

  DailyMatchNotification? _notification;
  bool _isLoading = false;
  String? _statusMessage;
  String? _errorMessage;

  DailyMatchNotification? get notification => _notification;
  bool get isLoading => _isLoading;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;
  bool get usesRemoteBackend => _repository.usesRemoteBackend;
  DateTime get now => _clock();

  Future<void> loadActiveMatch() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _notification = await _repository.fetchActiveMatch(userId);
    } on MatchingRepositoryException catch (error) {
      _errorMessage = error.message;
    } on Object {
      _errorMessage = 'Could not load your daily match.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> triggerDailyMatch() async {
    _isLoading = true;
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();

    try {
      final createdCount = await _repository.runDailyMatching();
      _notification = await _repository.fetchActiveMatch(userId);
      _statusMessage = createdCount > 0
          ? 'Daily matching ran: $createdCount new match(es) created.'
          : 'Daily matching ran: all eligible users are already paired.';
    } on MatchingRepositoryException catch (error) {
      _errorMessage = error.message;
    } on Object {
      _errorMessage = 'Could not run daily matching.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}