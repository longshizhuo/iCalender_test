// lib/main.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// 引入中文日期支持
import 'package:intl/date_symbol_data_local.dart'; 
import 'logic/calendar_provider.dart';
import 'ui/pages/month_view_page.dart';

import 'data/services/notification_service.dart'; 

void main() async {
  // 确保 Flutter 绑定初始化
  WidgetsFlutterBinding.ensureInitialized();
  // 初始化日期格式化数据 (为了显示中文日历)
  await initializeDateFormatting();

  // 初始化通知
  await NotificationService().init();


  runApp(
    // 注入全局状态管理器
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CalendarProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TimeFlow',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true, // 使用最新的 Material 3 设计风格
      ),
      home: MonthViewPage(),
    );
  }
}