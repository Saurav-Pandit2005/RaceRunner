enum RunOutcome { achieved, stopped, cancelled }

RunOutcome classifyRun({
  required double distance,
  required double targetDistance,
  required int duration,
}) {
  if (!distance.isFinite ||
      !targetDistance.isFinite ||
      distance <= 0 ||
      targetDistance <= 0 ||
      duration <= 0) {
    return RunOutcome.cancelled;
  }
  return distance >= targetDistance ? RunOutcome.achieved : RunOutcome.stopped;
}
