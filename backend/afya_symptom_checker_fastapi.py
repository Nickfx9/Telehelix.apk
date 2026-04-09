# backend/afya_symptom_checker_fastapi.py

from fastapi import FastAPI
from pydantic import BaseModel
import os
from dotenv import load_dotenv
from openai import OpenAI

# Load environment variables
load_dotenv()

app = FastAPI(title="Afya Symptom Checker")

# Set up OpenAI client
client = OpenAI(api_key=os.getenv("OPENAI_API_KEY"))

# Input model
class SymptomRequest(BaseModel):
    symptoms: list[str]

@app.get("/health")
def health_check():
    return {"status": "ok"}

@app.post("/check_symptoms")
def check_symptoms(request: SymptomRequest):
    # Build prompt for OpenAI
    prompt = f"""
    A patient reports the following symptoms: {", ".join(request.symptoms)}.
    Provide:
    1. Possible conditions (max 3).
    2. Advice for the patient.
    3. Urgency level (low, medium, high).
    Return only in JSON format.
    """

    response = client.chat.completions.create(
        model=os.getenv("OPENAI_MODEL", "gpt-4"),
        messages=[{"role": "user", "content": prompt}],
        temperature=0.3
    )

    return {"result": response.choices[0].message.content}
