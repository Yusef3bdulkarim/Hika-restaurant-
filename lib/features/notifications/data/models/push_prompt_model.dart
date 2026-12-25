import '../../../../core/utils/json_readers.dart';
import '../../domain/entities/push_prompt.dart';

/// The stored form of [prompt]: `{times, orderId}`.
Map<String, dynamic> pushPromptToJson(PushPrompt prompt) => {
  'times': prompt.times,
  'orderId': prompt.lastOrderId,
};

/// A count read back from [json]. Times below 1 or not whole, or an empty
/// order id, throws [FormatException]; a missing or wrongly typed value
/// throws [TypeError].
PushPrompt pushPromptFromJson(Object? json) {
  final map = json as Map<String, dynamic>;
  final times = readInt(map, 'times');
  if (times < 1) throw FormatException('Times below 1', times);
  return PushPrompt(
    times: times,
    lastOrderId: readNonEmptyString(map, 'orderId'),
  );
}
