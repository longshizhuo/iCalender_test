// lib/ui/pages/editor_page.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../../data/models/event_model.dart';
import '../../logic/calendar_provider.dart';

class EditorPage extends StatefulWidget {
  final DateTime? selectedDate;
  final EventModel? event;

  const EditorPage({super.key, this.selectedDate, this.event});

  @override
  _EditorPageState createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late TextEditingController _titleController;
  late DateTime _startTime;
  late DateTime _endTime;
  String? _rrule; 

  final Map<String?, String> _repeatOptions = {
    null: '不重复',
    'FREQ=DAILY': '每天重复',
    'FREQ=WEEKLY': '每周重复',
    'FREQ=MONTHLY': '每月重复',
    'FREQ=YEARLY': '每年重复',
  };

  @override
  void initState() {
    super.initState();
    if (widget.event != null) {
      _titleController = TextEditingController(text: widget.event!.title);
      _startTime = widget.event!.startTime;
      _endTime = widget.event!.endTime;
      _rrule = widget.event!.rrule;
    } else {
      _titleController = TextEditingController();
      _startTime = widget.selectedDate ?? DateTime.now();
      _endTime = _startTime.add(Duration(hours: 1));
      _rrule = null;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  // 修改后的保存逻辑
  Future<void> _saveEvent() async { // <--- 1. 加上 async
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请输入标题')));
      return;
    }

    final newEvent = EventModel(
      id: widget.event?.id,
      uid: widget.event?.uid ?? const Uuid().v4(),
      title: _titleController.text,
      startTime: _startTime,
      endTime: _endTime,
      rrule: _rrule,
      isAllDay: false,
    );

    final provider = Provider.of<CalendarProvider>(context, listen: false);
    
    // 显示一个 loading 圈，防止用户重复点击
    showDialog(
      context: context, 
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator())
    );

    try {
      if (widget.event != null) {
        await provider.updateEvent(newEvent); // <--- 2. 加上 await
      } else {
        await provider.addEvent(newEvent);    // <--- 3. 加上 await
      }
      
      // 关闭 Loading 圈
      Navigator.pop(context); 
      // 关闭编辑页面
      Navigator.pop(context);
      
    } catch (e) {
      // 关闭 Loading 圈
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('保存失败: $e')));
    }
  }

  // --- 新增：删除逻辑 ---
  void _deleteEvent() {
    if (widget.event?.id == null) return;
    
    // 弹出确认框
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('确认删除?'),
        content: Text('删除后无法恢复'),
        actions: [
          TextButton(
            child: Text('取消'),
            onPressed: () => Navigator.pop(ctx),
          ),
          TextButton(
            child: Text('删除', style: TextStyle(color: Colors.red)),
            onPressed: () async { // <--- 加上 async
              Navigator.pop(ctx); 
              // 加上 await
              await Provider.of<CalendarProvider>(context, listen: false)
                  .deleteEvent(widget.event!.id!);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickDateTime(bool isStart) async {
    final initialDate = isStart ? _startTime : _endTime;
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );
    if (time == null) return;

    final newDateTime = DateTime(
      date.year, date.month, date.day, time.hour, time.minute
    );

    setState(() {
      if (isStart) {
        _startTime = newDateTime;
        if (_startTime.isAfter(_endTime)) {
          _endTime = _startTime.add(Duration(hours: 1));
        }
      } else {
        _endTime = newDateTime;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // 判断是否是编辑模式（如果是新建，就不显示删除按钮）
    bool isEditing = widget.event != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? '修改日程' : '新建日程'),
        actions: [
          IconButton(icon: Icon(Icons.check), onPressed: _saveEvent)
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: '日程标题',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
            ),
            SizedBox(height: 20),
            
            DropdownButtonFormField<String?>(
              initialValue: _rrule,
              decoration: InputDecoration(
                labelText: '重复规则',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.repeat),
              ),
              items: _repeatOptions.entries.map((entry) {
                return DropdownMenuItem<String?>(
                  value: entry.key,
                  child: Text(entry.value),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _rrule = value;
                });
              },
            ),
            SizedBox(height: 20),

            ListTile(
              leading: Icon(Icons.access_time, color: Colors.blue),
              title: Text('开始时间'),
              subtitle: Text(DateFormat('yyyy-MM-dd HH:mm').format(_startTime)),
              onTap: () => _pickDateTime(true),
            ),
            Divider(),
            ListTile(
              leading: Icon(Icons.access_time_filled, color: Colors.red),
              title: Text('结束时间'),
              subtitle: Text(DateFormat('yyyy-MM-dd HH:mm').format(_endTime)),
              onTap: () => _pickDateTime(false),
            ),

            // --- 新增：底部的大删除按钮 ---
            if (isEditing) ...[
              SizedBox(height: 40),
              SizedBox(
                width: double.infinity, // 按钮占满宽度
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[50], // 浅红色背景
                    foregroundColor: Colors.red, // 红色文字
                    elevation: 0,
                  ),
                  icon: Icon(Icons.delete),
                  label: Text('删除此日程'),
                  onPressed: _deleteEvent,
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}