// lib/logic/calendar_provider.dart

import 'package:flutter/foundation.dart';
import 'package:table_calendar/table_calendar.dart';
import '../data/database/db_helper.dart';
import '../data/models/event_model.dart';

import '../data/services/notification_service.dart';
import '../data/services/subscription_service.dart';

class CalendarProvider with ChangeNotifier {
  final DBHelper _dbHelper = DBHelper();
  final NotificationService _notifService = NotificationService(); // 提醒服务
  final SubscriptionService _subService = SubscriptionService();   // 订阅服务
  
  List<EventModel> _events = [];
  List<EventModel> get events => _events;

  Future<void> loadEvents() async {
    final data = await _dbHelper.queryAllEvents();
    _events = data.map((e) => EventModel.fromMap(e)).toList();
    notifyListeners();
  }

  // 添加日程 + 注册提醒
  Future<void> addEvent(EventModel event) async {
    // 1. 插入数据库，获取生成的 ID
    int id = await _dbHelper.insertEvent(event.toMap());
    
    // 2. 注册闹钟 (如果时间没过)
    await _notifService.scheduleNotification(id, event.title, event.startTime);
    
    await loadEvents();
  }

  // 删除日程 + 取消提醒
  Future<void> deleteEvent(int id) async {
    // 1. 取消闹钟
    await _notifService.cancelNotification(id);
    
    // 2. 删除数据库
    await _dbHelper.deleteEvent(id);
    
    await loadEvents();
  }

  // 更新日程 + 重置提醒
  Future<void> updateEvent(EventModel event) async {
    if (event.id == null) return;
    
    await _dbHelper.updateEvent(event.toMap());
    
    // 先取消旧的，再设新的
    await _notifService.cancelNotification(event.id!);
    await _notifService.scheduleNotification(event.id!, event.title, event.startTime);
    
    await loadEvents();
  }

  // 新增：网络订阅功能
  Future<void> subscribeToUrl(String url) async {
    // 1. 下载并解析
    List<EventModel> remoteEvents = await _subService.fetchCalendar(url);
    
    // 2. 批量插入数据库
    for (var event in remoteEvents) {
      // 订阅的事件通常也需要提醒吗？这里暂不自动提醒，防止一下子响几十次
      await _dbHelper.insertEvent(event.toMap());
    }
    
    await loadEvents();
  }

  // 查询逻辑 (含重复规则)
  List<EventModel> getEventsForDay(DateTime day) {
    List<EventModel> results = [];
    for (var event in _events) {
      if (event.rrule == null || event.rrule!.isEmpty) {
        if (isSameDay(event.startTime, day)) {
          results.add(event);
        }
        continue;
      }
      if (day.isBefore(DateTime(event.startTime.year, event.startTime.month, event.startTime.day))) {
        continue;
      }
      bool isMatch = false;
      if (event.rrule!.contains('FREQ=DAILY')) {
        isMatch = true; 
      } else if (event.rrule!.contains('FREQ=WEEKLY')) {
        if (day.weekday == event.startTime.weekday) isMatch = true;
      } else if (event.rrule!.contains('FREQ=MONTHLY')) {
        if (day.day == event.startTime.day) isMatch = true;
      } else if (event.rrule!.contains('FREQ=YEARLY')) {
        if (day.month == event.startTime.month && day.day == event.startTime.day) isMatch = true;
      }

      if (isMatch) {
        results.add(EventModel(
          id: event.id,
          uid: event.uid,
          title: event.title,
          startTime: DateTime(day.year, day.month, day.day, event.startTime.hour, event.startTime.minute),
          endTime: DateTime(day.year, day.month, day.day, event.endTime.hour, event.endTime.minute),
          rrule: event.rrule,
          isAllDay: event.isAllDay
        ));
      }
    }
    return results;
  }
}