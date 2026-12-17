import 'package:dio/dio.dart';

import 'dto.dart';

/// SOS, support requests, personal recovery plan, and crisis resources.
class SupportApi {
  SupportApi(this._dio);

  final Dio _dio;

  /// POST /support/sos — immediate SOS with personal plan + crisis fallback
  /// resources (works for both paired and unpaired users).
  Future<SosResponse> triggerSos() async {
    try {
      final res = await _dio.post<Map<String, dynamic>>('/support/sos');
      return SosResponse.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /support/request — sends a support request with an optional note.
  Future<SupportRequestResult> sendSupportRequest({String? note}) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/support/request',
        data: {
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      );
      return SupportRequestResult.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// GET /support/requests/partner — active partner's recent support requests.
  Future<List<SupportRequestItem>> partnerRequests() async {
    try {
      final res = await _dio.get<List<dynamic>>('/support/requests/partner');
      return res.data!
          .map((e) => SupportRequestItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return const [];
      throw ApiException.fromDio(e);
    }
  }

  /// GET /support/requests/mine — caller's own recent support requests.
  Future<List<SupportRequestItem>> myRequests() async {
    try {
      final res = await _dio.get<List<dynamic>>('/support/requests/mine');
      return res.data!
          .map((e) => SupportRequestItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /support/requests/{requestId}/acknowledge — partner confirms receipt.
  Future<SupportRequestItem> acknowledge(int requestId) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/support/requests/$requestId/acknowledge',
      );
      return SupportRequestItem.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// GET /recovery-plan — returns null when no plan is saved yet (404).
  Future<RecoveryPlan?> recoveryPlan() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/recovery-plan');
      return RecoveryPlan.fromJson(res.data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ApiException.fromDio(e);
    }
  }

  /// POST /recovery-plan — creates or updates the user's personal recovery plan.
  Future<RecoveryPlan> saveRecoveryPlan({
    required String goal,
    List<String> copingStrategies = const [],
    List<String> triggers = const [],
    List<String> contacts = const [],
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/recovery-plan',
        data: {
          'goal': goal.trim(),
          'copingStrategies': copingStrategies,
          'triggers': triggers,
          'contacts': contacts,
        },
      );
      return RecoveryPlan.fromJson(res.data!);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// GET /resources — verified baseline and community crisis/support resources.
  Future<List<RecoveryResourceItem>> resources() async {
    try {
      final res = await _dio.get<List<dynamic>>('/resources');
      return res.data!
          .map((e) => RecoveryResourceItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
