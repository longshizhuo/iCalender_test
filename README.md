# TimeFlow (时光流) - 个人日程管理系统

- **TimeFlow** 是一款基于 **Flutter** 开发的现代化移动端日程管理应用。
- 本项目遵循 **RFC 5545 (iCalendar)** 国际标准，不仅实现了标准的日历视图与日程 CRUD 功能，还深度集成了 **中国农历、本地通知提醒 以及 ICS 格式的数据导入导出与网络订阅** 功能，旨在打造一个开放、高效且符合国人习惯的时间管理工具。
### ✨ 功能特性 (Features)
#### 📅 核心日历功能
- 多视图切换：支持 月视图 (Month) 与 周视图 (Week) 的无缝切换，适应不同时间维度的规划需求。
- 日程管理 (CRUD)：支持日程的创建、查看、编辑与删除。
- 重复规则 (RRULE)：基于 RFC 5545 标准，支持设置“每天、每周、每月、每年”的周期性重复事件。
#### 🏮 本地化适配
- 农历与节气：日历视图内置中国农历日期、传统节日（如春节、中秋）及二十四节气显示。
- 视觉优化：精心设计的 UI 布局，解决了公历与农历在同一格内的布局冲突，视觉清爽。
#### 🔔 智能提醒
- 精准通知：集成 Android 系统级通知（Notification），支持设置精确时间的日程提醒。
- 权限适配：适配 Android 13+ 通知权限及 Android 12+ 精确闹钟权限。
#### 🔄 数据互通与扩展
- 数据导出：支持将本地日程导出为标准的 .ics 文件文本，可直接导入 Google Calendar、Outlook 或 Apple Calendar。
- 网络订阅：支持通过 URL 订阅公共日历（如 GitHub 上的中国节假日安排），自动解析并同步至本地数据库。
### 🏗 项目架构 (Project Architecture)
- 本项目采用 MVVM (Model-View-ViewModel) 分层架构，实现了 UI、业务逻辑与数据层的解耦，易于维护和扩展。
#### 📂 核心文件目录结构

```
lib/
├── data/                          # 【数据层】负责数据持久化与外部通信
│   ├── database/
│   │   └── db_helper.dart         # SQLite 数据库管理 (单例模式)
│   ├── models/
│   │   └── event_model.dart       # 数据实体类 (映射 VEVENT 结构)
│   └── services/
│       ├── notification_service.dart # 本地通知服务 (Flutter Local Notifications)
│       └── subscription_service.dart # 网络订阅与 ICS 解析服务
│
├── logic/                         # 【逻辑层/ViewModel】状态管理
│   └── calendar_provider.dart     # 核心业务逻辑 (Provider)，连接 UI 与 Data
│
├── ui/                            # 【表现层】界面渲染
│   ├── pages/
│   │   ├── month_view_page.dart   # 首页：日历视图、侧滑删除、视图切换
│   │   └── editor_page.dart       # 编辑页：日程录入、重复规则设置
│   └── widgets/
│       └── (组件化代码)
│
└── main.dart                      # 程序入口与依赖注入
```


### 🛠️ 技术栈 (Tech Stack)
```- Language: Dart
- Framework: Flutter
- State Management: Provider
- Local Database: SQFlite (SQLite)
- Calendar UI: Table Calendar
- Notification: Flutter Local Notifications
- Data Parsing: Icalendar Parser (RFC 5545)
- Localization: Lunar (农历库)
```

### 🚀 如何运行 (Getting Started)
1. 环境准备
确保已安装 Flutter SDK (3.0+) 并配置好 Android 开发环境。
2. 获取依赖
在项目根目录运行：
```flutter pub get```
3. Android 配置说明 (重要)
由于使用了 Java 8 特性的通知库，项目已在 android/app/build.gradle 中开启了 Desugaring (脱糖) 支持：

```// 已配置无需手动修改
compileOptions {
    coreLibraryDesugaringEnabled true
    sourceCompatibility JavaVersion.VERSION_1_8
    targetCompatibility JavaVersion.VERSION_1_8
}
```

4. 运行应用
连接 Android 模拟器或真机：
```flutter run```

### ⚠️ 注意事项 (Notes)
- 模拟器时间：测试提醒功能时，请确保模拟器的系统时间与当前实际时间一致，否则可能导致闹钟不响。
- 权限授予：Android 13+：首次启动需允许“发送通知”权限。
- 精确闹钟：若提醒不触发，请检查应用详情中的“允许设置闹钟和提醒 (Alarms & reminders)”权限是否开启。
- 网络订阅：测试订阅功能时，建议使用稳定的 ICS 源（如 GitHub 托管的节假日日历），解析耗时取决于网络速度。
### 📝 开发心得
- 本项目通过 Flutter 实现了完整的日历业务闭环。在开发过程中，重点攻克了 RRULE 重复规则的动态计算、ICS 协议的文本解析 以及 Android 复杂的通知权限适配 等技术难点。通过 MVVM 架构的实践，使得代码结构清晰，具备良好的可扩展性。