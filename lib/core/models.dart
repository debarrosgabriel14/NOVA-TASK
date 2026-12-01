enum TaskPriority { low, normal, high }

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.createdAt,
    this.done = false,
    this.inProgress = false,
    this.priority = TaskPriority.normal,
  });
  final String id;
  final String title;
  final bool done;
  final bool inProgress;
  final TaskPriority priority;
  final DateTime createdAt;

  TaskItem copyWith({
    String? title,
    bool? done,
    bool? inProgress,
    TaskPriority? priority,
  }) => TaskItem(
    id: id,
    title: title ?? this.title,
    createdAt: createdAt,
    done: done ?? this.done,
    inProgress: (done ?? this.done) ? false : (inProgress ?? this.inProgress),
    priority: priority ?? this.priority,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'done': done,
    'inProgress': inProgress,
    'priority': priority.name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory TaskItem.fromJson(Map<String, dynamic> json) {
    final priority = json['priority'];
    if ((json.containsKey('inProgress') && json['inProgress'] is! bool) ||
        json['done'] is! bool ||
        !TaskPriority.values.any((p) => p.name == priority)) {
      throw const FormatException('Tarefa inválida no arquivo.');
    }
    return TaskItem(
      id: readText(json, 'id', max: 100),
      title: readText(json, 'title', max: 240),
      done: json['done'] as bool,
      inProgress: json['done'] == false && json['inProgress'] == true,
      priority: TaskPriority.values.firstWhere((p) => p.name == priority),
      createdAt: readDate(json, 'createdAt'),
    );
  }
}

class NoteItem {
  const NoteItem({
    required this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
  });
  final String id;
  final String title;
  final String body;
  final DateTime updatedAt;
  NoteItem copyWith({String? title, String? body, DateTime? updatedAt}) =>
      NoteItem(
        id: id,
        title: title ?? this.title,
        body: body ?? this.body,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'updatedAt': updatedAt.toIso8601String(),
  };
  factory NoteItem.fromJson(Map<String, dynamic> json) => NoteItem(
    id: readText(json, 'id', max: 100),
    title: readText(json, 'title', max: 240),
    body: readText(json, 'body', max: 200000, allowEmpty: true),
    updatedAt: readDate(json, 'updatedAt'),
  );
}

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.date,
    this.time,
  });
  final String id;
  final String title;
  final DateTime date;
  final String? time;
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'date': date.toIso8601String(),
    'time': time,
  };
  factory CalendarEvent.fromJson(Map<String, dynamic> json) {
    final time = json['time'];
    if (time != null && (time is! String || !validTime(time))) {
      throw const FormatException('Horário inválido no arquivo.');
    }
    final date = readDate(json, 'date');
    return CalendarEvent(
      id: readText(json, 'id', max: 100),
      title: readText(json, 'title', max: 240),
      date: DateTime(date.year, date.month, date.day),
      time: time as String?,
    );
  }
}

class FocusState {
  const FocusState({
    this.durationMinutes = 25,
    this.remainingSeconds = 1500,
    this.deadline,
    this.completedSessions = 0,
  });
  final int durationMinutes;
  final int remainingSeconds;
  final DateTime? deadline;
  final int completedSessions;
  Map<String, dynamic> toJson() => {
    'durationMinutes': durationMinutes,
    'remainingSeconds': remainingSeconds,
    'deadline': deadline?.toIso8601String(),
    'completedSessions': completedSessions,
  };
  factory FocusState.fromJson(Map<String, dynamic> json) {
    final minutes = json['durationMinutes'];
    final seconds = json['remainingSeconds'];
    final completed = json['completedSessions'];
    if (minutes is! int ||
        minutes < 1 ||
        minutes > 180 ||
        seconds is! int ||
        seconds < 0 ||
        seconds > minutes * 60 ||
        completed is! int ||
        completed < 0) {
      throw const FormatException('Estado de foco inválido no arquivo.');
    }
    return FocusState(
      durationMinutes: minutes,
      remainingSeconds: seconds,
      deadline: json['deadline'] == null ? null : readDate(json, 'deadline'),
      completedSessions: completed,
    );
  }
}

bool validTime(String value) =>
    RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(value);

String readText(
  Map<String, dynamic> json,
  String key, {
  required int max,
  bool allowEmpty = false,
}) {
  final value = json[key];
  if (value is! String ||
      value.length > max ||
      (!allowEmpty && value.trim().isEmpty)) {
    throw FormatException('Campo "$key" inválido no arquivo.');
  }
  return value;
}

DateTime readDate(Map<String, dynamic> json, String key) {
  final value = json[key];
  final date = value is String ? DateTime.tryParse(value) : null;
  final parts = value is String
      ? RegExp(
          r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.\d{1,6})?Z?$',
        ).firstMatch(value)
      : null;
  if (date == null ||
      parts == null ||
      date.year < 1900 ||
      date.year > 9999 ||
      date.year != int.parse(parts.group(1)!) ||
      date.month != int.parse(parts.group(2)!) ||
      date.day != int.parse(parts.group(3)!) ||
      date.hour != int.parse(parts.group(4)!) ||
      date.minute != int.parse(parts.group(5)!) ||
      date.second != int.parse(parts.group(6)!)) {
    throw FormatException('Data "$key" inválida no arquivo.');
  }
  return date;
}
