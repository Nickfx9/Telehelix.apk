import os
from dotenv import load_dotenv
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from openai import OpenAI

env_path = os.path.abspath(".env")

# 👇 manually clean first line if BOM is there
with open(env_path, "r", encoding="utf-8-sig") as f:
    content = f.read()

with open(env_path, "w", encoding="utf-8") as f:
    f.write(content)

# Reload env
load_dotenv(dotenv_path=env_path, override=True)

print("DEBUG OPENAI_API_KEY ->", os.getenv("OPENAI_API_KEY"))
print("DEBUG OPENAI_MODEL ->", os.getenv("OPENAI_MODEL"))

# Fail fast if API key is missing
if not os.getenv("OPENAI_API_KEY"):
    raise ValueError("OPENAI_API_KEY not found in .env!")

# Initialize FastAPI app
app = FastAPI()

# ⚡ Move CORS **immediately after app creation**
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Initialize OpenAI client
client = OpenAI(api_key=os.getenv("OPENAI_API_KEY"))

# Request model
class SymptomRequest(BaseModel):
    symptoms: str

@app.post("/check-symptoms")
async def check_symptoms(request: SymptomRequest):
    try:
        response = client.chat.completions.create(
            model=os.getenv("OPENAI_MODEL", "gpt-4"),
            messages=[
                {"role": "system", "content": "You are a helpful AI symptom checker."},
                {"role": "user", "content": f"My symptoms are: {request.symptoms}"}
            ],
        )
        result = response.choices[0].message.content
        return {"advice": result}
    except Exception as e:
        return {"error": str(e)}
