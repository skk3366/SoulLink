# 文本 LLM → 语音交互：完整技术链路

> 面试知识点：如何将一个纯文本 AI 模型改造成语音对话系统

## 核心问题

DeepSeek、ChatGPT 等 LLM 的 API 只接受文本输入、返回文本输出。
但用户期望的是语音交互（像打电话一样）。中间需要两个"翻译层"。

## 解决方案：ASR + LLM + TTS 三段式架构

```
用户语音 → [ASR] → 文本 → [LLM] → 回复文本 → [TTS] → 语音播放
```

### 第一段：ASR（Automatic Speech Recognition，语音识别）

**作用：** 把用户的语音转成文字，供 LLM 理解。

**选型对比：**

| 方案 | 优点 | 缺点 | 适用场景 |
|------|------|------|---------|
| OpenAI Whisper（本地） | 隐私好、免费、离线可用 | 需要本地 GPU | 隐私敏感场景 |
| faster-whisper | 比原版快 4x，显存占用低 | 准确率略有损失 | 生产环境首选 |
| 云端 ASR API（讯飞/百度） | 速度快、识别准 | 语音数据上传、按量付费 | 不涉及隐私的场景 |

**关键技术点：**
- Whisper 有多个模型大小（tiny/base/small/medium/large），越大越准但越慢
- 实际使用中 `medium` 或 `large-v3` 在中文场景下效果最好
- 支持流式识别：边录音边出文字，降低整体延迟

### 第二段：LLM（Large Language Model，大语言模型）

**作用：** 理解用户意图，生成有针对性的回复。

**关键技术点：**
- DeepSeek API 兼容 OpenAI 接口格式，可以用 `openai` SDK 直接调用
- 只需更改 `base_url` 和 `api_key` 即可切换
- 支持流式输出（Server-Sent Events），边生成边返回 token
- 角色人设通过 System Prompt 注入，不需要微调模型

```python
from openai import OpenAI

client = OpenAI(
    api_key="your-deepseek-key",
    base_url="https://api.deepseek.com"
)

response = client.chat.completions.create(
    model="deepseek-chat",
    messages=[
        {"role": "system", "content": "你是一个温柔的女性朋友..."},
        {"role": "user", "content": "我今天好累"}
    ],
    stream=True  # 流式输出
)

for chunk in response:
    print(chunk.choices[0].delta.content, end="")
```

### 第三段：TTS（Text-to-Speech，语音合成）

**作用：** 把 LLM 的文字回复转成语音，播放给用户。

**选型对比：**

| 方案 | 声音质量 | 延迟 | 隐私 | 定制能力 |
|------|---------|------|------|---------|
| GPT-SoVITS（本地） | 高（接近真人） | 中 | 完全本地 | 支持声音克隆 |
| ChatTTS（本地） | 中高 | 中 | 完全本地 | 支持少量控制 |
| Edge-TTS（云端） | 中 | 低 | 数据走微软 | 预设声音 |
| 火山引擎 TTS（云端） | 高 | 低 | 数据上传 | 支持声音克隆 |

**声音克隆原理（GPT-SoVITS）：**
1. 录制几分钟的目标声音样本
2. 模型提取声音特征（音色、语调、节奏）
3. 训练后，输入任意文字即可用该声音朗读
4. 只需 ~5 分钟干净音频即可完成克隆

## 整体架构设计

```
┌──────────────────────────────────────┐
│          FastAPI 后端服务              │
│                                      │
│  ┌────────┐  ┌───────┐  ┌────────┐  │
│  │ Whisper│→ │ LLM   │→ │TTS引擎 │  │
│  │ (ASR)  │  │(DeepSeek)│ │(GPT-SoVITS)│ │
│  └────────┘  └───────┘  └────────┘  │
│       ↑            ↑           ↓      │
│       │      SQLite 记忆库    音频文件  │
│  音频输入                   音频输出   │
└───────┼──────────────────────┼────────┘
        │                      │
   ┌────┴────┐           ┌────┴────┐
   │ Flutter  │           │ Flutter  │
   │ 手机端   │           │ 桌面端   │
   └─────────┘           └─────────┘
```

## 面试可以怎么讲

> "这个项目的核心挑战是：DeepSeek 只提供文本 API，但用户需要语音交互。
> 我设计了 ASR + LLM + TTS 的三段式架构，用 Whisper 做语音识别，
> DeepSeek 做对话生成，GPT-SoVITS 做语音合成。
> 考虑到隐私需求，ASR 和 TTS 都部署在本地，
> 只有文本数据经过 DeepSeek API，语音数据不会离开用户设备。"
