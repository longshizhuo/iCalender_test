// lib/data/services/subscription_service.dart

import 'package:http/http.dart' as http;
import 'package:icalendar_parser/icalendar_parser.dart';
import 'package:uuid/uuid.dart';
import '../models/event_model.dart';
import 'dart:convert'; // 用于手动处理乱码(可选)

class SubscriptionService {
  // 下载并解析订阅
  Future<List<EventModel>> fetchCalendar(String url) async {
    try {
      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        String body = response.body; 
        
        // 1. 解析 ICS
        final iCalendar = ICalendar.fromString(body);
        List<EventModel> newEvents = [];

        // 2. 适配 v2.0.0 的数据结构：data 是一个 List，不是 Map
        // 它的结构通常是：[{'type': 'VEVENT', 'summary': '...'}, ...]
        final dataList = iCalendar.data;

        for (var item in dataList) {
          // 确保是 Map 类型
          if (item is! Map<String, dynamic>) continue;
          
          // 只处理事件类型 (VEVENT)
          if (item['type'] != 'VEVENT') continue;

          // 解析时间
          DateTime? start = _parseIcsTime(item['dtstart']);
          DateTime? end = _parseIcsTime(item['dtend']);
          String summary = item['summary']?.toString() ?? '订阅事件';
          String? rrule = item['rrule']?.toString();

          if (start != null) {
            end ??= start.add(const Duration(hours: 1));
            
            // 判断是否全天 (根据 dtstart 的原始字符串长度，如果是8位如20230101通常是全天)
            bool isAllDay = item['dtstart'].toString().length == 8;

            newEvents.add(EventModel(
              uid: const Uuid().v4(),
              title: "[订阅] $summary",
              startTime: start,
              endTime: end,
              rrule: rrule,
              isAllDay: isAllDay,
            ));
          }
        }
        return newEvents;
      } else {
        throw Exception('下载失败: ${response.statusCode}');
      }
    } catch (e) {
      print("订阅错误: $e"); 
      rethrow;
    }
  }

  DateTime? _parseIcsTime(dynamic dt) {
    if (dt == null) return null;
    try {
      if (dt is IcsDateTime) return dt.toDateTime();
      String s = dt.toString().replaceAll(RegExp(r'[-:]'), '').split('T')[0];
      return DateTime.parse(s); 
    } catch (e) {
      return null;
    }
  }
}