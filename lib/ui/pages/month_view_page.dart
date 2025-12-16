// lib/ui/pages/month_view_page.dart

import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart'; // 用于生成唯一ID
import 'package:intl/intl.dart'; // 用于格式化时间显示
import '../../logic/calendar_provider.dart';
import '../../data/models/event_model.dart';

class MonthViewPage extends StatefulWidget {
  @override
  _MonthViewPageState createState() => _MonthViewPageState();
}

class _MonthViewPageState extends State<MonthViewPage> {
  DateTime _focusedDay = DateTime.now(); // 当前日历显示的月份
  DateTime? _selectedDay; // 用户点击选中的日期

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    // 页面初始化完成后，让 Provider 去加载数据
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CalendarProvider>(context, listen: false).loadEvents();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('TimeFlow 日历')),
      body: Column(
        children: [
          // --- 1. 日历组件区域 ---
          Consumer<CalendarProvider>(
            builder: (context, provider, child) {
              return TableCalendar(
                locale: 'zh_CN', // 如果报错，暂时删掉这行，后续教你配置中文
                firstDay: DateTime.utc(2020, 1, 1),
                lastDay: DateTime.utc(2030, 12, 31),
                focusedDay: _focusedDay,
                currentDay: DateTime.now(),
                
                // 选中样式逻辑
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                
                // 加载事件的小圆点 (关键)
                eventLoader: (day) => provider.getEventsForDay(day),
                
                // 点击日期回调
                onDaySelected: (selectedDay, focusedDay) {
                  setState(() {
                    _selectedDay = selectedDay;
                    _focusedDay = focusedDay; // 更新日历翻页状态
                  });
                },
                onPageChanged: (focusedDay) {
                  _focusedDay = focusedDay;
                },
                
                // 样式美化
                calendarStyle: CalendarStyle(
                  markerDecoration: BoxDecoration(
                    color: Colors.blue, // 有日程的日期下面显示蓝色小圆点
                    shape: BoxShape.circle,
                  ),
                  todayDecoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  selectedDecoration: BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                  ),
                ),
                headerStyle: HeaderStyle(
                  formatButtonVisible: false, // 隐藏 "2 weeks" 按钮
                  titleCentered: true,
                ),
              );
            },
          ),
          
          const Divider(height: 1),

          // --- 2. 选中日期的日程列表 ---
          Expanded(
            child: Consumer<CalendarProvider>(
              builder: (context, provider, child) {
                // 获取当前选中日期的事件
                final events = _selectedDay == null 
                    ? [] 
                    : provider.getEventsForDay(_selectedDay!);
                
                if (events.isEmpty) {
                  return Center(child: Text("今天没有安排", style: TextStyle(color: Colors.grey)));
                }

                return ListView.builder(
                  itemCount: events.length,
                  itemBuilder: (context, index) {
                    final event = events[index];
                    return Dismissible(
                      // 滑动删除功能
                      key: Key(event.id.toString()),
                      background: Container(color: Colors.red),
                      onDismissed: (direction) {
                        provider.deleteEvent(event.id!);
                      },
                      child: ListTile(
                        leading: Icon(Icons.event, color: Colors.blue),
                        title: Text(event.title),
                        subtitle: Text(DateFormat('HH:mm').format(event.startTime)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      
      // --- 3. 临时的测试按钮 (点击直接添加数据) ---
      floatingActionButton: FloatingActionButton(
        child: Icon(Icons.add),
        onPressed: () {
          // 这里我们先模拟添加数据，下一阶段再做输入框页面
          if (_selectedDay == null) return;
          
          final newEvent = EventModel(
            uid: const Uuid().v4(),
            title: "测试日程 ${DateTime.now().minute}:${DateTime.now().second}",
            startTime: _selectedDay!,
            endTime: _selectedDay!.add(Duration(hours: 1)),
          );
          
          // 调用 Provider 添加数据
          Provider.of<CalendarProvider>(context, listen: false).addEvent(newEvent);
          
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('已添加测试日程')));
        },
      ),
    );
  }
}