// lib/data/models/event_model.dart

class EventModel {
  final int? id;            // 数据库自增ID
  final String uid;         // 唯一标识 (用于同步)
  final String title;       // 标题
  final DateTime startTime; // 开始时间
  final DateTime endTime;   // 结束时间
  final String? rrule;      // 重复规则 (RFC 5545)
  final bool isAllDay;      // 全天事件

  EventModel({
    this.id,
    required this.uid,
    required this.title,
    required this.startTime,
    required this.endTime,
    this.rrule,
    this.isAllDay = false,
  });

  // 1. 转为 Map (存入数据库用)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uid': uid,
      'title': title,
      'dt_start': startTime.millisecondsSinceEpoch,
      'dt_end': endTime.millisecondsSinceEpoch,
      'rrule': rrule,
      'is_all_day': isAllDay ? 1 : 0,
    };
  }

  // 2. 从 Map 转为对象 (读取数据库用)
  factory EventModel.fromMap(Map<String, dynamic> map) {
    return EventModel(
      id: map['id'],
      uid: map['uid'],
      title: map['title'],
      startTime: DateTime.fromMillisecondsSinceEpoch(map['dt_start']),
      endTime: DateTime.fromMillisecondsSinceEpoch(map['dt_end']),
      rrule: map['rrule'],
      isAllDay: map['is_all_day'] == 1,
    );
  }
}