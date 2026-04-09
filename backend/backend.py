import os
import json
import logging
from typing import Union, List
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from dotenv import load_dotenv
from openai import OpenAI
import langid
from googletrans import Translator

# ----------------------------
# Suppress noisy logs
# ----------------------------
logging.getLogger("uvicorn.access").setLevel(logging.WARNING)

# ----------------------------
# Load environment variables
# ----------------------------
env_path = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".env"))
load_dotenv(dotenv_path=env_path)

if not os.getenv("OPENAI_API_KEY"):
    raise ValueError("OPENAI_API_KEY not found in .env!")

# ----------------------------
# Initialize FastAPI app
# ----------------------------
app = FastAPI(title="AfyaConnect Symptom Checker")

# ----------------------------
# CORS configuration
# ----------------------------
origins = [
    "http://localhost:3000",
    "http://127.0.0.1:3000",
    "http://192.168.0.103:3000",
    "http://192.168.0.104:3000",
    "*"
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ----------------------------
# Initialize OpenAI and Translator
# ----------------------------
client = OpenAI(api_key=os.getenv("OPENAI_API_KEY"))
translator = Translator()

# ----------------------------
# Request model
# ----------------------------
class SymptomRequest(BaseModel):
    symptoms: Union[str, List[str]]

# ----------------------------
# Helper: Make response friendly & simple
# ----------------------------
def make_friendly_response(condition_data, lang):
    """Format AI’s output and translate automatically."""
    try:
        condition_text = ", ".join(condition_data.get("possible_conditions", []))
        urgency = condition_data.get("urgency", "unknown")
        next_steps = condition_data.get("next_steps", [])
    except Exception:
        condition_text, urgency, next_steps = "Unknown", "low", ["Please describe your symptoms more clearly."]

    # Base message (English)
    friendly_message = (
        f"It looks like you may have {condition_text}. "
        f"The urgency level is {urgency}. "
        f"Here’s what you can do next: " + "; ".join(next_steps)
    )

    disclaimer = "This is not a medical diagnosis. Please consult a qualified doctor if symptoms worsen."

    # 🌍 Translation section (synchronous, safe)
    try:
        if lang == "sw":
            translated_message = translator.translate(friendly_message, dest="sw").text
            translated_steps = [translator.translate(step, dest="sw").text for step in next_steps]
            friendly_message = translated_message
            next_steps = translated_steps
            disclaimer = "Hii sio utambuzi wa kitabibu. Tafadhali wasiliana na daktari ikiwa dalili zitazidi."

        elif lang == "so":
            translated_message = translator.translate(friendly_message, dest="so").text
            translated_steps = [translator.translate(step, dest="so").text for step in next_steps]
            friendly_message = translated_message
            next_steps = translated_steps
            disclaimer = "Tani ma ahan go'aan caafimaad. Fadlan la xiriir dhakhtar haddii calaamaduhu ay sii daraan."

    except Exception as e:
        disclaimer = f"(Translation failed: {e})"

    return {
        "possible_conditions": condition_data.get("possible_conditions", []),
        "urgency": urgency,
        "next_steps": next_steps,
        "language_detected": lang,
        "message": friendly_message,
        "disclaimer": disclaimer
    }

# ----------------------------
# Symptom checker route
# ----------------------------
@app.post("/check-symptoms")
async def check_symptoms(request: SymptomRequest):
    try:
        # Convert list to string if needed
        symptoms_text = ", ".join(request.symptoms) if isinstance(request.symptoms, list) else request.symptoms

        # 🌍 Detect language automatically
        try:
            lang, _ = langid.classify(symptoms_text)
            text_lower = symptoms_text.lower()

            # Manual fallback for Swahili and Somali
            swahili_keywords = ["homa", "kikohozi", "uchovu", "maumivu", "tumbo", "kichwa", "baridi", "njaa", "mgongo"]
            somali_keywords = ["qandho", "xanuun", "calool", "madax", "qufac", "dhiig", "jirro"]

            if any(word in text_lower for word in swahili_keywords):
                lang = "sw"
            elif any(word in text_lower for word in somali_keywords):
                lang = "so"

        except Exception:
            lang = "en"

        # AI system prompt
        system_prompt = """
        You are a helpful, friendly AI symptom checker designed for ordinary users.
        - Use simple, clear language.
        - Avoid medical jargon.
        - Base your reasoning on common medical knowledge.
        - Always respond ONLY in valid JSON like this:
        {
          "possible_conditions": ["condition1", "condition2"],
          "urgency": "low/medium/high",
          "next_steps": ["step1", "step2"]
        }
        Do NOT include any text outside the JSON.
        """

        # OpenAI API call
        response = client.chat.completions.create(
            model=os.getenv("OPENAI_MODEL", "gpt-4o-mini"),
            messages=[
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": f"My symptoms are: {symptoms_text}"}
            ],
        )

        result_text = response.choices[0].message.content.strip()

        try:
            result_json = json.loads(result_text)
        except json.JSONDecodeError:
            return {
                "error": "AI did not return valid JSON.",
                "raw_response": result_text
            }

        # Make multilingual response
        final_response = make_friendly_response(result_json, lang)
        return final_response

    except Exception as e:
        return {"error": str(e)}

# ----------------------------
# Health check route
# ----------------------------
@app.get("/")
async def root():
    return {"message": "AfyaConnect Symptom Checker is running successfully!"}
