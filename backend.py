import os
from fastapi import FastAPI
from pydantic import BaseModel
from dotenv import load_dotenv
from openai import OpenAI

# Load environment variables from .env
load_dotenv()

# Initialize FastAPI app
app = FastAPI()

# Initialize OpenAI client
client = OpenAI(api_key=os.getenv("OPENAI_API_KEY"))

# Request model for symptom input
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
