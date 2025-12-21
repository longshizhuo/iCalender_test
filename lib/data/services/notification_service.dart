// lib/data/services/notification_service.dart

import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

// ！！！必须有下面这一行 class 定义！！！
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();

    // --- 新增：强制设置时区为上海 (解决模拟器时区错乱问题) ---
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));
    } catch (e) {
      print("设置时区失败 (可能是本地库没加载完): $e");
    }
    // ----------------------------------------------------


    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings();
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );
    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
    
    if (Platform.isAndroid) {
      final androidImpl = flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
    }
  }

  Future<void> scheduleNotification(int id, String title, DateTime scheduledTime) async {
    if (scheduledTime.isBefore(DateTime.now())) return;

// --- 新增：打印调试日志 ---
    print("====== 闹钟调试日志 ======");
    print("1. 当前手机时间: ${DateTime.now()}");
    print("2. 用户设定时间: $scheduledTime");
    
    final tzTime = tz.TZDateTime.from(scheduledTime, tz.local);
    print("3. 转换后时区时间: $tzTime");
    
    if (scheduledTime.isBefore(DateTime.now())) {
      print("❌ 错误：设定时间在当前时间之前，闹钟不会响！");
      return;
    } else {
      print("✅ 状态：时间有效，准备注册闹钟...");
    }
    // -------------------------

    await flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      '日程提醒',
      title,
      tz.TZDateTime.from(scheduledTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'timeflow_channel', 'TimeFlow 提醒',
          importance: Importance.max, priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id);
  }

  // --- 新增：立即发送测试通知 ---
  Future<void> showTestNotification() async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'timeflow_channel', // 必须和定时通知用同一个 ID，这样才能测出渠道是否被关
      'TimeFlow 提醒',
      importance: Importance.max,
      priority: Priority.high,
    );
    
    const NotificationDetails details = NotificationDetails(android: androidDetails);
    
    await flutterLocalNotificationsPlugin.show(
      8888, // 一个临时的 ID
      '测试通知',
      '如果您看到这条消息，说明通知权限是正常的！',
      details,
    );
  }
}