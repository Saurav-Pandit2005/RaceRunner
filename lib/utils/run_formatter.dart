class RunFormatter {
  RunFormatter._();
  static String formatDuration(int seconds) =>
      '${(seconds ~/ 3600).toString().padLeft(2, '0')}:${((seconds % 3600) ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
  static String formatPace(int duration, double distance) {
    if (!distance.isFinite || distance <= 0 || duration <= 0) {
      return '--';
    }
    final pace = (duration / distance).round();
    return '${pace ~/ 60}:${(pace % 60).toString().padLeft(2, '0')}';
  }

  static String formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
