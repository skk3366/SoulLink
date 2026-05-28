# SoulLink — 环境搭建指南

## 前置依赖（需要安装的软件）

### 1. Flutter SDK

Flutter 是 Google 的跨平台 UI 框架，用 Dart 语言开发。

**下载地址：** https://docs.flutter.dev/get-started/install/windows/mobile

**安装步骤：**
1. 下载 Flutter SDK 压缩包
2. 解压到目标目录（如 `C:\flutter`）
3. 将 `C:\flutter\bin` 添加到系统环境变量 PATH
4. 打开终端运行 `flutter doctor` 检查安装状态

**需要同时安装：**
- Android Studio（用于 Android 编译）
- VS Code + Flutter 插件（用于开发/调试）
- Chrome（用于 Web 端调试）

### 2. Python 3.10+

后端服务用 Python 开发。

**下载地址：** https://www.python.org/downloads/

**安装时勾选：** `Add Python to PATH`

### 3. CUDA Toolkit（GPU 加速）

RTX 4070 需要 CUDA 来加速 Whisper 和 GPT-SoVITS。

**下载地址：** https://developer.nvidia.com/cuda-downloads

你的显卡驱动已支持 CUDA 13.1，安装对应版本的 CUDA Toolkit 即可。

### 4. DeepSeek API Key

**注册地址：** https://platform.deepseek.com/

注册后在控制台创建 API Key，按量付费。

---

## Python 后端依赖（后续安装）

```bash
pip install fastapi uvicorn
pip install openai  # DeepSeek 兼容 OpenAI 接口格式
pip install whisper  # OpenAI 语音识别
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121  # GPU 版 PyTorch
# GPT-SoVITS 需要单独 clone 仓库安装，后续第二步再处理
```

---

## 项目目录结构（规划）

```
E:\ai探索计划\SoulLink\
├── README.md              # 项目说明
├── SETUP-GUIDE.md         # 环境搭建指南（本文件）
├── frontend/              # Flutter 前端项目
│   ├── lib/
│   │   ├── main.dart
│   │   ├── screens/       # 页面
│   │   ├── widgets/       # 组件
│   │   ├── services/      # API 调用
│   │   └── models/        # 数据模型
│   └── ...
├── backend/               # Python 后端服务
│   ├── server.py          # FastAPI 主服务
│   ├── asr_service.py     # Whisper 语音识别
│   ├── tts_service.py     # GPT-SoVITS 语音合成
│   ├── llm_service.py     # DeepSeek API 调用
│   ├── memory_service.py  # 长期记忆管理
│   ├── reminder_service.py# 定时提醒
│   ├── database.py        # SQLite 数据库
│   └── requirements.txt
├── data/                  # 本地数据（git 不跟踪）
│   ├── soullink.db        # SQLite 数据库
│   └── voice_model/       # GPT-SoVITS 模型和训练数据
└── docs/                  # 设计文档
    └── prompt-design.md   # AI 角色提示词设计
```
