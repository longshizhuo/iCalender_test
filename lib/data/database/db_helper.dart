// lib/data/database/db_helper.dart

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  // 单例模式：保证 App 运行期间只有一个数据库连接
  static final DBHelper _instance = DBHelper._internal();
  factory DBHelper() => _instance;
  DBHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  // 初始化数据库
  Future<Database> _initDB() async {
    // 获取手机默认的数据库存储路径
    String path = join(await getDatabasesPath(), 'timeflow.db');
    
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        // 创建 events 表
        await db.execute('''
          CREATE TABLE events(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uid TEXT,
            title TEXT,
            dt_start INTEGER,
            dt_end INTEGER,
            rrule TEXT,
            is_all_day INTEGER
          )
        ''');
      },
    );
  }

  // --- 基础增删改查 ---

  // 插入
  Future<int> insertEvent(Map<String, dynamic> row) async {
    Database db = await database;
    return await db.insert('events', row);
  }

  // 查询所有
  Future<List<Map<String, dynamic>>> queryAllEvents() async {
    Database db = await database;
    // 按开始时间排序
    return await db.query('events', orderBy: 'dt_start ASC');
  }

  // 删除
  Future<int> deleteEvent(int id) async {
    Database db = await database;
    return await db.delete('events', where: 'id = ?', whereArgs: [id]);
  }

// 更新日程
  Future<int> updateEvent(Map<String, dynamic> row) async {
    Database db = await database;
    int id = row['id'];
    return await db.update('events', row, where: 'id = ?', whereArgs: [id]);
  }

}