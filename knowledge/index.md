# SoulLink 知识库 — 目录

本文件夹记录项目开发过程中的核心技术知识点，可作为面试参考材料。

## 文档列表

### [01 - 文本 LLM → 语音交互：完整技术链路](01-text-llm-to-voice-interaction.md)
如何将纯文本 AI 模型（DeepSeek）改造成语音对话系统。
- ASR + LLM + TTS 三段式架构
- 各环节的技术选型对比（Whisper、GPT-SoVITS、DeepSeek API）
- 声音克隆原理（GPT-SoVITS）
- 整体系统架构设计

### [02 - 语音交互延迟优化：从 10 秒到 2 秒](02-streaming-pipeline-optimization.md)
如何通过全链路流式处理大幅降低语音对话延迟。
- 串行方案 vs 流式方案的对比
- 流式 ASR、流式 LLM、流式 TTS 的实现原理
- 句子切分策略（首句优先）
- WebSocket 在流式架构中的作用

### [03 - 隐私优先的 AI 应用设计](03-privacy-first-ai-design.md)
如何设计"数据不出本地"的 AI 应用。
- 最小数据暴露原则
- 数据流向分析（什么数据留在本地，什么必须联网）
- 与竞品（豆包、ChatGPT）的隐私对比

### [04 - AI 长期记忆系统设计](04-long-term-memory-design.md)
如何让 AI 跨会话"记住"用户。
- 三层记忆架构：短期 / 长期 / 语义检索
- 对话后自动提取关键信息
- 向量检索实现相关记忆召回
- 记忆注入 Prompt 的策略

### [05 - 竞品分析：猫娘计划 N.E.K.O.](05-competitor-analysis-neko.md)
对开源竞品 N.E.K.O.（MIT 协议）的深度技术分析。
- 多服务器分离架构
- Realtime API vs 本地 ASR/TTS 的技术路线对比
- TTS 适配器模式（多引擎统一接口）
- 三层记忆系统的具体实现（压缩、二次压缩、审阅、语义检索+Rerank）
- 提示词设计原则（"朋友有自己的兴趣"）
- 可直接借鉴的工程细节（流式重采样、语音打断、对话审阅防崩坏）

### [06 - 技术板块总览](06-technical-modules-overview.md)
项目 6 个核心板块的构成与关系。
- AI 对话引擎 / 语音交互系统 / 记忆系统
- 后端服务 / Flutter 前端 / 隐私与安全
- 板块间依赖关系与开发顺序
