# SoulLink — 私人 AI 语音陪伴系统

## 项目简介

SoulLink 是一个私人定制的 AI 语音陪伴系统。它不是工具，而是一个"存在"——
一个记得你、理解你、在你需要的时候陪伴你的 AI 伙伴。

## 核心理念

- **隐私至上**：所有数据存储在本地，对话不会上传到任何第三方平台
- **真实对话**：基于 MiniMax 大语言模型，不是关键词匹配，是真正的理解
- **语音交互**：MiniMax 语音合成 + 流式传输，像跟真人打电话一样自然交流
- **长期记忆**：它记得你的生活、情绪、聊过的每一件事
- **温柔而坚定**：平时像好友，你失控时会严厉地拉你回来

## 技术栈

| 模块 | 技术方案 |
|------|---------|
| 前端 | Flutter (Dart) — 手机 + 桌面双端 |
| 后端 | Python FastAPI — 本地服务 |
| AI 对话 | MiniMax Text-01（大语言模型） |
| 语音合成 (TTS) | MiniMax Speech-02（流式语音合成） |
| 数据存储 | SQLite（本地） |
| 前后端通信 | REST API + WebSocket（流式对话） |

## 系统架构

```
┌──────────────────────────────────────────┐
│          电脑本地后台 (Python)            │
│                                          │
│  FastAPI 服务 ──→ MiniMax Text-01 (对话)  │
│       │         └→ MiniMax Speech-02 (语音)│
│       └──→ SQLite (本地记忆存储)          │
└──────────────────────┼───────────────────┘
                       │ WiFi / 本地网络
              ┌────────┴────────┐
              │                 │
       手机 Flutter App    电脑 Flutter 桌面
```

## 语音流水线

```
用户输入 → MiniMax Text-01(理解+生成回复) → MiniMax Speech-02(文字→语音流) → 实时播放
```

## 主要功能

- **流式对话**：WebSocket 实时传输，打字机效果逐字显示
- **语音合成**：MiniMax TTS 高质量语音输出，支持多种音色
- **角色系统**：可自定义 AI 伙伴的姓名、性格、说话风格
- **长期记忆**：记住用户的生活细节和对话历史
- **双端适配**：Flutter 跨平台，手机和桌面共用一套代码
- **隐私保护**：所有数据本地存储，API Key 本地管理

## 项目结构

```
SoulLink/
├── frontend/            # Flutter 前端
│   └── lib/
│       └── main.dart    # 聊天界面 + 设置面板 + WebSocket 通信
├── backend/             # Python 后端
│   └── server.py        # FastAPI 服务 + MiniMax API 对接
├── data/                # 本地数据（git 不跟踪）
├── docs/                # 设计文档
│   └── prompt-design.md # AI 角色提示词设计
└── knowledge/           # 技术调研文档
```

## Getting Started

### Prerequisites

- Flutter SDK 3.x
- Python 3.10+
- MiniMax API Key（[注册地址](https://platform.minimaxi.com/)）

### Backend

```bash
cd backend
pip install fastapi uvicorn openai
python server.py
# 服务启动在 http://localhost:8080
```

### Frontend

```bash
cd frontend
flutter pub get
flutter run
```

### Configure

启动后在 App 设置页面填入 MiniMax API Key 即可使用。

## License

MIT
