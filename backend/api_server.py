from flask import Flask, request, jsonify
from flask_cors import CORS
import pickle
import os
import numpy as np
import base64
import mediapipe as mp
from datetime import datetime

app = Flask(__name__)
CORS(app)

print("=" * 50)
print("STARTING GESTURE TALK API SERVER")
print("=" * 50)

# Load model
MODEL_PATH = "gesture_model.pkl"

if not os.path.exists(MODEL_PATH):
    print(f"❌ Model file not found: {MODEL_PATH}")
    exit(1)

with open(MODEL_PATH, "rb") as f:
    model = pickle.load(f)

print("✅ Model loaded successfully!")

# MediaPipe setup (doesn't need OpenCV for landmark detection)
mp_hands = mp.solutions.hands
hands = mp_hands.Hands(
    static_image_mode=False,
    max_num_hands=1,
    min_detection_confidence=0.7,
    min_tracking_confidence=0.7
)

print("✅ MediaPipe initialized")

# Store sentences
user_sessions = {}
COMMAND_WORDS = {"DELETE", "CLEAR", "SPACE", "SPEAK"}

def smart_grammar_parser(words):
    clean_words = [w for w in words if w.upper() not in COMMAND_WORDS]
    text = " ".join(clean_words)
    
    if not text.strip():
        return ""

    patterns = {
        "HELLO YOU": "Hello, how are you?",
        "YOU OK": "Are you okay?",
        "HOW YOU": "How are you?",
        "I FINE": "I am fine.",
        "THANK YOU": "Thank you!",
        "GOOD MORNING": "Good morning!",
        "GOOD NIGHT": "Good night!",
        "WHAT YOU NAME": "What is your name?",
        "MY NAME": "My name is...",
        "I LOVE YOU": "I love you!",
        "PLEASE HELP": "Please help me.",
        "EXCUSE ME": "Excuse me.",
        "I SORRY": "I am sorry.",
        "NICE MEET YOU": "Nice to meet you!",
        "SEE YOU LATER": "See you later!",
        "GOOD BYE": "Goodbye!",
        "YES PLEASE": "Yes, please.",
        "NO THANK YOU": "No, thank you.",
        "I HUNGRY": "I am hungry.",
        "I THIRSTY": "I am thirsty.",
    }
    
    text_upper = text.upper()
    if text_upper in patterns:
        return patterns[text_upper]
    
    final = text.capitalize()
    question_words = ["what", "how", "why", "when", "where", "who", "is", "are", "can", "do"]
    if any(text.lower().startswith(q) for q in question_words):
        final += "?"
    else:
        final += "."
    
    return final


@app.route('/')
def home():
    return jsonify({
        "status": "online",
        "app": "Gesture Talk API",
        "version": "1.0.0",
        "endpoints": {
            "predict": "/api/predict [POST]",
            "get_sentence": "/api/sentence/<user_id> [GET]",
            "clear": "/api/clear/<user_id> [POST]",
            "undo": "/api/undo/<user_id> [POST]",
            "speak": "/api/speak/<user_id> [GET]"
        }
    })


@app.route('/api/predict', methods=['POST'])
def predict_gesture():
    try:
        data = request.json
        
        if not data or 'image' not in data:
            return jsonify({"success": False, "error": "No image provided"}), 400
        
        # Decode base64 image
        image_bytes = base64.b64decode(data['image'])
        
        # Convert to numpy array
        nparr = np.frombuffer(image_bytes, np.uint8)
        
        # Use OpenCV only for decoding (headless version)
        try:
            import cv2
            img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
            if img is None:
                return jsonify({"success": False, "error": "Cannot decode image"}), 400
            img = cv2.flip(img, 1)
            img_rgb = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
        except ImportError:
            # Fallback if cv2 not available
            return jsonify({"success": False, "error": "OpenCV not installed"}), 500
        
        user_id = data.get('user_id', 'default')
        
        # Process with MediaPipe
        results = hands.process(img_rgb)
        
        response = {
            "success": True,
            "hand_detected": False,
            "prediction": "",
            "sentence": "",
            "display_word": "",
            "action": "none",
            "word_count": 0,
            "raw_words": []
        }
        
        if results.multi_hand_landmarks:
            response["hand_detected"] = True
            
            for hand_landmarks in results.multi_hand_landmarks:
                landmarks = []
                for lm in hand_landmarks.landmark:
                    landmarks.append(lm.x)
                    landmarks.append(lm.y)
                
                # Predict
                prediction = model.predict([landmarks])[0]
                response["prediction"] = prediction
                
                # Initialize session
                if user_id not in user_sessions:
                    user_sessions[user_id] = []
                
                prediction_upper = prediction.upper()
                
                if prediction_upper == "DELETE":
                    user_sessions[user_id] = []
                    response["action"] = "clear_all"
                    response["display_word"] = "ALL CLEARED"
                elif prediction_upper == "CLEAR":
                    if user_sessions[user_id]:
                        removed = user_sessions[user_id].pop()
                        response["action"] = "undo_last"
                        response["display_word"] = f"Removed: {removed}"
                elif prediction_upper == "SPACE":
                    user_sessions[user_id].append(" ")
                    response["display_word"] = "[SPACE]"
                elif prediction_upper not in COMMAND_WORDS:
                    user_sessions[user_id].append(prediction)
                    response["action"] = "word_added"
                    response["display_word"] = prediction
                
                response["sentence"] = smart_grammar_parser(user_sessions[user_id])
                response["word_count"] = len(user_sessions[user_id])
                response["raw_words"] = user_sessions[user_id].copy()
                
                break
        
        return jsonify(response)
    
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 500


@app.route('/api/sentence/<user_id>', methods=['GET'])
def get_sentence(user_id):
    words = user_sessions.get(user_id, [])
    return jsonify({
        "success": True,
        "sentence": smart_grammar_parser(words),
        "words": words,
        "word_count": len(words)
    })


@app.route('/api/clear/<user_id>', methods=['POST'])
def clear_sentence(user_id):
    user_sessions[user_id] = []
    return jsonify({"success": True, "message": "Cleared"})


@app.route('/api/undo/<user_id>', methods=['POST'])
def undo_word(user_id):
    if user_id in user_sessions and user_sessions[user_id]:
        removed = user_sessions[user_id].pop()
        return jsonify({
            "success": True,
            "removed": removed,
            "current_sentence": smart_grammar_parser(user_sessions[user_id])
        })
    return jsonify({"success": False, "message": "Nothing to undo"})


@app.route('/api/speak/<user_id>', methods=['GET'])
def get_speak_text(user_id):
    words = user_sessions.get(user_id, [])
    sentence = smart_grammar_parser(words)
    return jsonify({
        "success": True,
        "text": sentence,
        "ready_to_speak": len(sentence) > 0
    })


if __name__ == '__main__':
    print("\n" + "=" * 50)
    print("🚀 Server STARTED!")
    print("📍 http://localhost:8095")
    print("=" * 50)
    app.run(host='0.0.0.0', port=8095, debug=False)