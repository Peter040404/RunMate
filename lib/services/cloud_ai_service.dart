import 'package:cloud_functions/cloud_functions.dart';

class CloudAiService {
  final FirebaseFunctions functions;

  CloudAiService({FirebaseFunctions? functions})
    : functions = functions ??
          FirebaseFunctions.instanceFor(region: 'asia-southeast1');

  Future<String> ask({
    required String question,
    required String localAnalysis,
    required List<Map<String, String>> conversation,
  }) async {
    final result = await functions.httpsCallable('coachChat').call({
      'question': question,
      'localAnalysis': localAnalysis,
      'conversation': conversation,
    });
    final data = Map<String, dynamic>.from(result.data as Map);
    final reply = data['reply']?.toString().trim() ?? '';
    if (reply.isEmpty) throw StateError('Cloud coach returned an empty reply.');
    return reply;
  }
}
