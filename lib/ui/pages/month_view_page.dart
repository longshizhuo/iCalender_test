// lib/ui/pages/month_view_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // 用于复制到剪贴板
import 'package:table_calendar/table_calendar.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:lunar/lunar.dart';

import '../../logic/calendar_provider.dart';
import '../../data/models/event_model.dart';
import 'editor_page.dart';

import '../../data/services/notification_service.dart';

class MonthViewPage extends StatefulWidget {
  const MonthViewPage({super.key});

  @override
  _MonthViewPageState createState() => _MonthViewPageState();
}

class _MonthViewPageState extends State<MonthViewPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  
  // 新增：控制当前是“月视图”还是“周视图”
  CalendarFormat _calendarFormat = CalendarFormat.month; 

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CalendarProvider>(context, listen: false).loadEvents();
    });
  }

  // --- 导出功能 (RFC 5545 生成器) ---
  void _showExportDialog() {
    final events = Provider.of<CalendarProvider>(context, listen: false).events;
    
    // 1. 拼接 ICS 格式字符串
    StringBuffer sb = StringBuffer();
    sb.writeln('BEGIN:VCALENDAR');
    sb.writeln('VERSION:2.0');
    sb.writeln('PRODID:-//TimeFlow//CN');
    
    for (var e in events) {
      sb.writeln('BEGIN:VEVENT');
      sb.writeln('UID:${e.uid}');
      sb.writeln('SUMMARY:${e.title}');
      // 时间格式化为 20231001T120000
      String start = DateFormat('yyyyMMddTHHmmss').format(e.startTime);
      String end = DateFormat('yyyyMMddTHHmmss').format(e.endTime);
      sb.writeln('DTSTART:$start');
      sb.writeln('DTEND:$end');
      if (e.rrule != null && e.rrule!.isNotEmpty) {
        sb.writeln('RRULE:${e.rrule}');
      }
      sb.writeln('END:VEVENT');
    }
    sb.writeln('END:VCALENDAR');

    String icsContent = sb.toString();

    // 2. 弹窗显示
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('导出日程 (ICS格式)'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('您可以复制下方内容，保存为 .ics 文件以导入其他日历：', 
                style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(8),
                color: Colors.grey[200],
                child: SelectableText(icsContent, style: const TextStyle(fontFamily: 'monospace', fontSize: 10)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: const Text('复制'),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: icsContent));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已复制到剪贴板')));
              Navigator.pop(ctx);
            },
          ),
          TextButton(
            child: const Text('关闭'),
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
  }

  // 自定义格子 (保持我们之前的完美优化)
  Widget _buildCalendarCell(DateTime day, {required bool isSelected, required bool isToday, required bool hasEvent}) {
    Lunar lunar = Lunar.fromDate(day);
    String lunarText = lunar.getDayInChinese();
    if (lunar.getDay() == 1) lunarText = "${lunar.getMonthInChinese()}月";
    if (lunar.getFestivals().isNotEmpty) lunarText = lunar.getFestivals()[0];
    if (lunar.getJieQi().isNotEmpty) lunarText = lunar.getJieQi();

    Color numColor = Colors.black;
    Color lunarColor = Colors.grey;
    BoxDecoration? numDecoration;

    if (isSelected) {
      numDecoration = const BoxDecoration(color: Colors.blue, shape: BoxShape.circle);
      numColor = Colors.white;
      lunarColor = Colors.blue;
    } else if (isToday) {
      numDecoration = BoxDecoration(color: Colors.blue.withOpacity(0.3), shape: BoxShape.circle);
      numColor = Colors.blue;
    }

    if (!isSelected && !isToday && (day.weekday == 6 || day.weekday == 7)) {
      numColor = Colors.black87;
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 32, height: 32,
            alignment: Alignment.center,
            decoration: numDecoration,
            child: Text('${day.day}', style: TextStyle(color: numColor, fontSize: 15, fontWeight: FontWeight.bold)),
          ),
          if (hasEvent)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 2),
              width: 5, height: 5,
              decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
            )
          else
            const SizedBox(height: 9),
          Text(lunarText, style: TextStyle(color: lunarColor, fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
appBar: AppBar(
        title: const Text('TimeFlow 日历'),
        actions: [

          // // --- 新增：测试通知按钮 ---
          // IconButton(
          //   icon: const Icon(Icons.notifications_active, color: Colors.orange), // 橙色铃铛
          //   tooltip: "测试通知权限",
          //   onPressed: () async {
          //     // 调用 Service 发送
          //     await NotificationService().showTestNotification();
          //   },
          // ),
          // // -----------------------


          // --- 新增：网络订阅按钮 ---
          IconButton(
            icon: const Icon(Icons.cloud_download),
            tooltip: "订阅网络日历",
            onPressed: () {
              // 默认提供一个中国节假日的 ICS 地址 (GitHub 源)
              final controller = TextEditingController(
                text: "https://www.shuyz.com/githubfiles/china-holiday-calender/master/holidayCal.ics"
              );
              
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('订阅日历'),
                  content: TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      labelText: 'ICS 链接 URL',
                      hintText: 'http://example.com/calendar.ics',
                    ),
                  ),
                  actions: [
                    TextButton(
                      child: const Text('取消'), 
                      onPressed: () => Navigator.pop(ctx)
                    ),
                    TextButton(
                      child: const Text('订阅'),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('正在下载并解析...'))
                        );
                        
                        try {
                          await Provider.of<CalendarProvider>(context, listen: false)
                              .subscribeToUrl(controller.text);
                          
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('订阅成功！'))
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('失败: $e'))
                          );
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          ),
          // -----------------------

          // 原来的导出按钮
          IconButton(
            icon: const Icon(Icons.upload_file),
            tooltip: "导出日程",
            onPressed: _showExportDialog,
          )
        ],
      ),
      body: Column(
        children: [
          Consumer<CalendarProvider>(
            builder: (context, provider, child) {
              return TableCalendar(
                locale: 'zh_CN',
                firstDay: DateTime.utc(2020, 1, 1),
                lastDay: DateTime.utc(2030, 12, 31),
                focusedDay: _focusedDay,
                currentDay: DateTime.now(),
                
                // --- 新增：视图切换配置 ---
                calendarFormat: _calendarFormat, // 绑定当前视图状态
                onFormatChanged: (format) {
                  // 当用户点击“周”或“月”时触发
                  setState(() {
                    _calendarFormat = format;
                  });
                },
                availableCalendarFormats: const {
                  CalendarFormat.month: '月视图',
                  CalendarFormat.week: '周视图',
                  // CalendarFormat.twoWeeks: '双周', // 如果需要也可以加
                },
                // ---------------------
                
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                eventLoader: (day) => provider.getEventsForDay(day),
                
                onDaySelected: (selectedDay, focusedDay) {
                  setState(() {
                    _selectedDay = selectedDay;
                    _focusedDay = focusedDay;
                  });
                },
                onPageChanged: (focusedDay) {
                  _focusedDay = focusedDay;
                },

                calendarBuilders: CalendarBuilders(
                  defaultBuilder: (context, day, focusedDay) => 
                      _buildCalendarCell(day, isSelected: false, isToday: false, hasEvent: provider.getEventsForDay(day).isNotEmpty),
                  selectedBuilder: (context, day, focusedDay) => 
                      _buildCalendarCell(day, isSelected: true, isToday: false, hasEvent: provider.getEventsForDay(day).isNotEmpty),
                  todayBuilder: (context, day, focusedDay) => 
                      _buildCalendarCell(day, isSelected: false, isToday: true, hasEvent: provider.getEventsForDay(day).isNotEmpty),
                ),

                calendarStyle: const CalendarStyle(markersMaxCount: 0),
                headerStyle: const HeaderStyle(
                  formatButtonVisible: true, // 开启切换按钮
                  formatButtonShowsNext: false, // 点击不直接跳下一个，而是显示文字
                  titleCentered: true,
                ),
                
                // 增加行高，防止农历文字溢出
                rowHeight: 60, 
              );
            },
          ),
          const Divider(height: 1),

          Expanded(
            child: Consumer<CalendarProvider>(
              builder: (context, provider, child) {
                final events = _selectedDay == null ? [] : provider.getEventsForDay(_selectedDay!);
                
                if (events.isEmpty) {
                  return const Center(child: Text("今天没有安排\n点击右下角添加", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)));
                }

                return ListView.builder(
                  itemCount: events.length,
                  itemBuilder: (context, index) {
                    final event = events[index];
                    return Dismissible(
                      key: Key(event.id.toString()),
                      direction: DismissDirection.endToStart,
                      background: Container(color: Colors.red, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: const Icon(Icons.delete, color: Colors.white)),
                      onDismissed: (direction) {
                        provider.deleteEvent(event.id!);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('已删除: ${event.title}')));
                      },
                      child: Card(
                        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: ListTile(
                          leading: const CircleAvatar(backgroundColor: Colors.blue, child: Icon(Icons.event, color: Colors.white, size: 20)),
                          title: Text(event.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text("${DateFormat('HH:mm').format(event.startTime)} - ${DateFormat('HH:mm').format(event.endTime)}"),
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => EditorPage(event: event)));
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => EditorPage(selectedDate: _selectedDay)));
        },
      ),
    );
  }
}