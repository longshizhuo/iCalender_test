// lib/logic/calendar_provider.dart

import 'package:flutter/foundation.dart';
import 'package:table_calendar/table_calendar.dart'; // 为了使用 isSameDay
import '../data/database/db_helper.dart';
import '../data/models/event_model.dart';

class CalendarProvider with ChangeNotifier {
  final DBHelper _dbHelper = DBHelper();
  
  // 内存中的日程列表
  List<EventModel> _events = [];
  
  // 给 UI 使用的 Getter
  List<EventModel> get events => _events;

  // 1. 加载所有日程 (查数据库)
  Future<void> loadEvents() async {
    final data = await _dbHelper.queryAllEvents();
    _events = data.map((e) => EventModel.fromMap(e)).toList();
    // 核心：通知 UI 刷新，如果不调这个，界面不会变
    notifyListeners(); 
  }

  // 2. 添加日程
  Future<void> addEvent(EventModel event) async {
    await _dbHelper.insertEvent(event.toMap());
    await loadEvents(); // 添加完后重新加载，刷新界面
  }

  // 3. 删除日程
  Future<void> deleteEvent(int id) async {
    await _dbHelper.deleteEvent(id);
    await loadEvents();
  }
  
  // 4. 获取指定日期的日程 (给日历组件用的)
  // 目前先做简单的单次匹配，后续我们会在这里加入 RRULE 重复规则的逻辑
  List<EventModel> getEventsForDay(DateTime day) {
    return _events.where((event) {
      return isSameDay(event.startTime, day);
    }).toList();
  }
}