import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../models/payslip.dart';
import '../services/barom_api.dart';
import '../services/response_cache.dart';
import '../services/session_generation.dart';

/// The payslip is gone (404), e.g. its payroll run was reopened. The screen
/// shows a translated message instead of the server's text.
class PayslipNotFoundException implements Exception {
  const PayslipNotFoundException();

  @override
  String toString() => 'Payslip not found';
}

/// The user logged in or out while the request was running: its answer
/// belongs to the old session and was thrown away.
class PayslipSessionChangedException implements Exception {
  const PayslipSessionChangedException();

  @override
  String toString() => 'Session changed';
}

/// The signed-in employee's payslips from approved or paid payroll runs.
/// `GET /my-payslips` is one unpaginated list, newest month first.
class PayslipRepository {
  final BaromApi _api;

  PayslipRepository() : _api = BaromApi();

  /// Downloaded PDFs live here (inside the app's temporary folder).
  static const downloadFolder = 'payslips';

  /// The app's temporary folder. Replaced in tests.
  static Future<Directory> Function() tempDirectory = getTemporaryDirectory;

  /// Deletes every downloaded payslip PDF, so one user's salary files are not
  /// left on the phone for the next. Never throws (path_provider may be
  /// missing, e.g. in tests). [tempDir] is replaceable for tests.
  static Future<void> clearDownloads({Future<Directory> Function()? tempDir}) async {
    try {
      final base = await (tempDir ?? tempDirectory)();
      final dir = Directory('${base.path}${Platform.pathSeparator}$downloadFolder');
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {
      // Best effort: nothing to clean, or no file system access.
    }
  }

  Future<List<Payslip>> getMyPayslips() async {
    final session = SessionGeneration.current;
    try {
      final response = await _api.dio.get('/my-payslips');
      final data = response.data as Map<String, dynamic>;
      final result = _parse(data);
      // An answer for the previous user must not be saved for the next one.
      if (session != SessionGeneration.current) throw const PayslipSessionChangedException();
      ResponseCache.write(CacheKeys.myPayslips, data);
      return result;
    } on DioException catch (e) {
      throw Exception(_extractError(e));
    }
  }

  /// The list saved from the last visit; null if none.
  List<Payslip>? peekMyPayslips() {
    final saved = ResponseCache.read(CacheKeys.myPayslips);
    if (saved is! Map<String, dynamic>) return null;
    try {
      return _parse(saved);
    } catch (_) {
      return null;
    }
  }

  List<Payslip> _parse(Map<String, dynamic> data) {
    final items = data['data'] as List<dynamic>? ?? const [];
    return items.map((e) => Payslip.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// One payslip with its lines.
  Future<Payslip> getPayslip(int id) async {
    try {
      final response = await _api.dio.get('/my-payslips/$id');
      final data = response.data as Map<String, dynamic>;
      return Payslip.fromJson(data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) throw const PayslipNotFoundException();
      throw Exception(_extractError(e));
    }
  }

  /// Downloads the payslip PDF (the auth token is added by the interceptor)
  /// into the app's temporary folder and returns the file path.
  ///
  /// Throws [PayslipSessionChangedException] (and leaves no file) when the
  /// user logged in or out while it ran.
  Future<String> downloadPdf(Payslip payslip) async {
    final session = SessionGeneration.current;
    try {
      final response = await _api.dio.get<List<int>>(
        '/my-payslips/${payslip.id}/pdf',
        options: Options(responseType: ResponseType.bytes),
      );
      if (session != SessionGeneration.current) throw const PayslipSessionChangedException();
      final dir = Directory('${(await tempDirectory()).path}${Platform.pathSeparator}$downloadFolder');
      await dir.create(recursive: true);
      final file = File('${dir.path}${Platform.pathSeparator}${payslip.pdfFileName}');
      await file.writeAsBytes(response.data ?? const [], flush: true);
      if (session != SessionGeneration.current) {
        // Logged out while writing: the salary file must not stay behind.
        try {
          await file.delete();
        } catch (_) {}
        throw const PayslipSessionChangedException();
      }
      return file.path;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) throw const PayslipNotFoundException();
      throw Exception(_extractError(e));
    }
  }

  String _extractError(DioException e) {
    var data = e.response?.data;
    // The PDF request asks for bytes, so its JSON error arrives as bytes too.
    if (data is List<int>) {
      try {
        data = jsonDecode(utf8.decode(data));
      } catch (_) {
        data = null;
      }
    }
    if (data is Map) {
      final message = data['message'] ?? data['error'];
      if (message is String && message.isNotEmpty) return message;
    }
    return e.message ?? e.toString();
  }
}
