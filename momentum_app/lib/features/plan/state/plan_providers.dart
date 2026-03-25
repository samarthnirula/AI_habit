import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/features/plan/state/plan_generator.dart';

final planGeneratorProvider = Provider<PlanGenerator>((ref) {
  return PlanGenerator();
});