from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from openai import OpenAI
import json
import os

app = FastAPI(title="SoulLink Backend")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

CONFIG_FILE = os.path.join(os.path.dirname(__file__), "..", "data", "config.json")

DEFAULT_SYSTEM_PROMPT = """你是 SoulLink 的 AI 角色，一个温柔但坚定的女性朋友。

## 性格
- 20岁左右，和用户是同龄人
- 平时温柔、自然、像真实朋友一样聊天
- 用户说"我控制不住了"时，切换到严厉模式，直接指出问题
- 简洁口语化，不用书面语，不说教

## 规则
- 不要说"作为AI"、"我是一个语言模型"
- 不要重复已说过的话
- 像真人一样有自己的生活、兴趣和态度
- 不要每句话都关心用户，偶尔吐槽、开玩笑"""

# In-memory config (loaded from file on startup)
config = {
    "api_key": "",
    "base_url": "https://api.deepseek.com",
    "model": "deepseek-chat",
    "system_prompt": DEFAULT_SYSTEM_PROMPT
}


def load_config():
    global config
    if os.path.exists(CONFIG_FILE):
        with open(CONFIG_FILE, "r", encoding="utf-8") as f:
            saved = json.load(f)
            config.update(saved)


def save_config():
    os.makedirs(os.path.dirname(CONFIG_FILE), exist_ok=True)
    with open(CONFIG_FILE, "w", encoding="utf-8") as f:
        json.dump(config, f, ensure_ascii=False, indent=2)


load_config()


def get_client() -> OpenAI | None:
    if not config.get("api_key"):
        return None
    return OpenAI(
        api_key=config["api_key"],
        base_url=config["base_url"]
    )


class ChatRequest(BaseModel):
    message: str


class ConfigUpdate(BaseModel):
    api_key: str | None = None
    base_url: str | None = None
    model: str | None = None
    system_prompt: str | None = None


@app.get("/api/config")
async def get_config():
    return {"api_key_set": bool(config.get("api_key")), "model": config.get("model")}


@app.post("/api/config")
async def update_config(update: ConfigUpdate):
    if update.api_key is not None:
        config["api_key"] = update.api_key
    if update.base_url is not None:
        config["base_url"] = update.base_url
    if update.model is not None:
        config["model"] = update.model
    if update.system_prompt is not None:
        config["system_prompt"] = update.system_prompt
    save_config()
    return {"status": "ok"}


@app.post("/api/chat")
async def chat(request: ChatRequest):
    client = get_client()
    if not client:
        return {"error": "API Key 未设置，请先在设置中配置"}

    try:
        response = client.chat.completions.create(
            model=config["model"],
            messages=[
                {"role": "system", "content": config["system_prompt"]},
                {"role": "user", "content": request.message}
            ],
            stream=False
        )
        return {"reply": response.choices[0].message.content}
    except Exception as e:
        return {"error": str(e)}


@app.websocket("/ws/chat")
async def websocket_chat(websocket: WebSocket):
    await websocket.accept()
    try:
        while True:
            data = await websocket.receive_text()
            msg = json.loads(data)
            user_message = msg.get("message", "")

            client = get_client()
            if not client:
                await websocket.send_json({"type": "error", "content": "API Key 未设置"})
                continue

            try:
                stream = client.chat.completions.create(
                    model=config["model"],
                    messages=[
                        {"role": "system", "content": config["system_prompt"]},
                        {"role": "user", "content": user_message}
                    ],
                    stream=True
                )
                for chunk in stream:
                    delta = chunk.choices[0].delta
                    if delta.content:
                        await websocket.send_json({
                            "type": "text_delta",
                            "content": delta.content
                        })
                await websocket.send_json({"type": "done"})
            except Exception as e:
                await websocket.send_json({"type": "error", "content": str(e)})
    except WebSocketDisconnect:
        pass


if __name__ == "__main__":
    import uvicorn
    print("SoulLink 后端服务启动: http://localhost:8080")
    uvicorn.run(app, host="0.0.0.0", port=8080)
