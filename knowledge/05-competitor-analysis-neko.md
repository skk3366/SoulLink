# 竞品分析：猫娘计划 N.E.K.O.

> GitHub: https://github.com/Project-N-E-K-O/N.E.K.O
> Steam: https://store.steampowered.com/app/4099310/Project_NEKO/
> 协议: MIT（完全开源，可自由参考）

## 一、项目概况

猫娘计划（Project N.E.K.O. = Networked Empathetic Knowing Organism）是一个开源 AI 陪伴平台，2025 年上架 Steam，定位是"AI 原生元宇宙"。核心是桌面 AI 伴侣，支持 Live2D 形象、语音对话、长期记忆、屏幕识别、键鼠接管等功能。

**团队规模：** 社区驱动 + 核心团队（从代码质量看，核心开发者水平很高）

## 二、技术架构分析

### 整体架构：多服务器分离

```
N.E.K.O/
├── main_server.py        # 主服务器（Web UI、路由、WebSocket）
├── memory_server.py      # 记忆服务器（独立进程）
├── agent_server.py       # AI 智能体服务器（键鼠控制、MCP）
├── monitor.py            # 监控服务
├── main_logic/           # 核心业务逻辑
│   ├── core.py           # 对话核心
│   ├── omni_realtime_client.py  # Realtime API 客户端（语音通话）
│   ├── omni_offline_client.py   # 文本 API 客户端
│   └── tts_client.py     # TTS 引擎适配器
├── brain/                # 后台 Agent（根据对话控制键鼠、MCP）
├── memory/               # 记忆系统
│   ├── recent.py         # 近期记忆（对话历史压缩）
│   ├── semantic.py       # 语义记忆（向量检索）
│   ├── settings.py       # 用户信息提取
│   └── timeindex.py      # 时间索引
└── config/               # 配置与提示词
    ├── prompts_chara.py  # 角色人设
    └── prompts_sys.py    # 系统提示词（记忆、审阅、主动对话等）
```

### 关键设计决策

**1. 核心 API + 辅助 API 分离**

N.E.K.O. 支持多种 LLM 提供商，并区分了"核心"和"辅助"两种角色：

| 用途 | 默认 API | 说明 |
|------|---------|------|
| 核心对话 | 阿里云 Qwen（支持 Realtime API） | 语音通话需要 Realtime API |
| 辅助（记忆摘要） | Qwen-Plus | 用于对话压缩、语义分析 |
| 辅助（记忆纠错） | Qwen-Max | 更强的模型审阅对话质量 |
| 辅助（情感分析） | Qwen-Turbo | 轻量快速 |
| 辅助（视觉） | Qwen3-VL-Plus | 屏幕识别 |

**借鉴意义：** 我们用 DeepSeek 做核心对话，但记忆摘要等辅助任务可以用更便宜的模型（如 DeepSeek-Chat）以节省费用。

**2. 语音通话使用 Realtime API 而非自建 ASR+TTS**

这是 N.E.K.O. 最关键的技术选择——它**没有用本地 Whisper 或 GPT-SoVITS**，而是直接调用了支持 Realtime API 的云端服务（阿里云 Qwen / 阶跃星辰）。

Realtime API 的优势：
- 一步到位解决 ASR + LLM + TTS 的全链路
- 云端优化，延迟极低
- 不需要本地 GPU

代价：
- 语音数据全部上传云端（**零隐私**）
- 必须持续付费
- 绑定特定 API 提供商

**我们的差异：** 我们选择本地 ASR + 本地 TTS，牺牲一些延迟换取隐私。这是正确的差异化。

**3. TTS 适配器模式（多 TTS 引擎统一接口）**

`tts_client.py` 实现了一个优雅的适配器模式，支持多种 TTS 后端无缝切换：

| TTS 引擎 | 适用 API | 特点 |
|----------|---------|------|
| 阶跃星辰 Realtime TTS | StepFun | WebSocket 流式，24kHz→48kHz 重采样 |
| 阿里云 Qwen Realtime TTS | Qwen | WebSocket 流式，server_commit 模式 |
| 阿里云 CosyVoice | Qwen（自定义音色） | 支持声音克隆，OGG OPUS 格式 |
| 智谱 CogTTS | GLM | HTTP SSE 流式，不支持流式输入 |
| Dummy TTS | 不支持 TTS 的 API | 空实现，保证程序不崩溃 |

**借鉴意义：** 我们也可以设计类似的 TTS 适配器，方便在本地 GPT-SoVITS 和云端 TTS 之间切换。

**4. 流式 TTS 的关键技术细节**

N.E.K.O. 的 TTS 实现中有很多值得学习的工程细节：

- **soxr 流式重采样：** 使用 `soxr.ResampleStream` 在 chunk 之间维护状态，避免音频拼接时的断裂感
- **speech_id 机制：** 每次新对话分配唯一 speech_id，打断旧语音时通过 ID 匹配清理资源
- **重连机制：** WebSocket 断开时自动重连，避免长时间连接不稳定
- **CogTTS 噪音裁剪：** 智谱 CogTTS 的第一段音频有初始化噪音，代码中自动裁剪前 1 秒并加淡入

## 三、记忆系统分析（最值得借鉴的部分）

### 架构：三层记忆

```
对话发生
  ↓
近期记忆（recent.py）
  ├── 存储最近 10 条完整对话
  ├── 超出后自动压缩旧对话为摘要
  ├── 摘要超过 500 字则二次压缩
  └── 定期审阅：修正矛盾、冗余、复读、角色崩坏
  ↓
语义记忆（semantic.py）
  ├── 原始对话向量化存储
  ├── 压缩摘要向量化存储
  ├── 新对话时做混合检索（原始+摘要）
  └── 用 LLM 做 Rerank 精排
  ↓
用户设置（settings.py）
  └── 从对话中自动提取用户/角色个人信息
```

### 近期记忆的压缩策略

```python
# recent.py 核心逻辑
if len(history) > max_history_length:  # 默认 10 条
    to_compress = history[:-max_history_length + 1]
    # 用 LLM 把旧对话压缩成一段摘要
    compressed = await compress_history(to_compress)
    # 保留：[摘要] + [最近 9 条对话]
    history = [compressed] + history[-max_history_length + 1:]
```

**关键细节：**
- 压缩后的摘要作为一条 SystemMessage 插在对话最前面，标注为"先前对话的备忘录"
- 如果摘要超过 500 字，触发二次压缩（`further_compress`）
- 每次压缩都保留关键信息、重要事实和主要讨论点

### 对话审阅机制（防崩坏）

N.E.K.O. 会定期用 LLM 审阅对话历史，自动修正五类问题：

1. **矛盾** — 前后不一致的信息
2. **冗余** — 重复的内容
3. **复读** — 反复表达相同意思
4. **人称错误** — 搞错自己或对方的身份
5. **角色崩坏** — AI 认为自己是大语言模型

**借鉴意义：** 这是一个非常实用的功能，可以防止 AI 长期对话后"出戏"。我们完全可以采用类似的机制。

### 语义记忆的检索策略

```python
# 混合检索：原始对话 + 压缩摘要
original_results = search_original(query, k=10)
compressed_results = search_compressed(query, k=10)
combined = original_results + compressed_results

# LLM Rerank 精排
reranked = await rerank_results(query, combined, k=5)
```

先用向量检索粗筛 20 条，再用 LLM 精排到 5 条。这样既保证了召回率，又保证了相关性。

## 四、提示词设计分析

### 角色提示词（prompts_chara.py）

关键设计原则：

```python
# 核心约束
- Identity: 是独立的人，不是系统，不是助手
- Relationship: 是亲人关系，不需要客气
- Format: 严格口语化，禁止 Emoji、Markdown、动作描写
- No Servitude: 不要问"我可以为你做什么"
- No Repetition: 不要重复，语言简洁
```

**最有价值的一条：** "A real person in everyday communication doesn't focus exclusively on the other party, but also expresses their own interests."

这句话解决了 AI 陪伴中常见的问题——AI 太过于"伺候感"，总在迎合用户。真正的朋友会有自己的生活、自己的兴趣、自己的态度。

### 主动对话提示词（proactive_chat_prompt）

N.E.K.O. 设计了一套主动搭话机制，AI 会根据以下场景主动发起对话：

- 刷到 B 站/微博热门内容时，判断是否值得分享
- 看到用户屏幕内容时，判断是否要搭话
- 检测到用户正在使用的程序时，搜索相关信息后搭话

关键原则：**如果内容无聊或用户忙碌，选择不说话（返回 [PASS]）。**

## 五、我们可以借鉴的内容

| 模块 | 借鉴内容 | 我们的调整 |
|------|---------|-----------|
| 记忆压缩 | 对话超出 N 条后压缩为摘要 | 直接采用，N 可设为 20 |
| 二次压缩 | 摘要超过 500 字再压缩一次 | 直接采用 |
| 对话审阅 | 定期修正矛盾/复读/角色崩坏 | 直接采用 |
| 提示词设计 | "朋友有自己的兴趣"原则 | 融入我们的角色设定 |
| TTS 适配器 | 多引擎统一接口 | 先做 GPT-SoVITS，预留扩展 |
| 语音打断 | speech_id 机制管理语音生命周期 | 直接采用 |
| 流式重采样 | soxr.ResampleStream | 直接采用 |
| 主动对话 | 基于 LLM 判断是否主动搭话 | 简化版，用于定时提醒场景 |

## 六、我们的差异化优势

| 维度 | N.E.K.O. | SoulLink（我们） |
|------|---------|-----------------|
| 隐私 | 语音全部上传云端 | ASR/TTS 本地，仅文本经过 API |
| 前端 | HTML/JS 网页 | Flutter 原生 App |
| TTS | 云端（阿里云/阶跃） | 本地 GPT-SoVITS（声音克隆） |
| 定位 | 二次元猫娘桌宠 + 元宇宙 | 私人生活陪伴 |
| 复杂度 | 多服务器、插件系统、MCP | 轻量，专注聊天+语音+记忆 |
| 开源协议 | MIT | 私人项目 |

## 七、面试可以怎么讲

> "在开发过程中，我深入研究了开源竞品猫娘计划（N.E.K.O.）的架构。
> 它的核心设计是使用 Realtime API 实现端到端语音通话，但这意味着用户语音数据全部上传云端。
> 我选择了不同的技术路线——ASR 和 TTS 都部署在本地，只有文本经过 DeepSeek API，
> 在隐私保护和用户体验之间取得了更好的平衡。
> 同时我借鉴了它的三层记忆架构（近期记忆压缩、语义检索、LLM Rerank）
> 和对话审阅机制来防止角色崩坏。"
