import cv2
import mediapipe as mp
import pickle
import pyttsx3
import time
import numpy as np
from collections import deque

# ==============================
# LOAD TRAINED MODEL
# ==============================
with open("gesture_model.pkl", "rb") as f:
    model = pickle.load(f)

# ==============================
# TEXT TO SPEECH SETUP
# ==============================
engine = pyttsx3.init()
engine.setProperty('rate', 150)
engine.setProperty('volume', 0.9)

# Get available voices
voices = engine.getProperty('voices')
if len(voices) > 1:
    engine.setProperty('voice', voices[1].id)  # Usually female voice

# ==============================
# MEDIAPIPE HAND SETUP
# ==============================
mp_hands = mp.solutions.hands
hands = mp_hands.Hands(
    static_image_mode=False,
    max_num_hands=1,
    min_detection_confidence=0.7,
    min_tracking_confidence=0.7
)
mp_draw = mp.solutions.drawing_utils

# ==============================
# OPEN CAMERA
# ==============================
cap = cv2.VideoCapture(0)
cap.set(cv2.CAP_PROP_FRAME_WIDTH, 1280)
cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 720)

# ==============================
# ENHANCED SETTINGS
# ==============================
COMMAND_WORDS = {"DELETE", "CLEAR", "SPACE", "SPEAK"}

# Cooldown settings
ADD_WORD_COOLDOWN = 1.5  # seconds between adding words
COMMAND_COOLDOWN = 1.0   # seconds between commands

# Gesture smoothing (requires N consecutive same predictions)
PREDICTION_BUFFER_SIZE = 5
prediction_buffer = deque(maxlen=PREDICTION_BUFFER_SIZE)

# Visual feedback settings
FEEDBACK_DURATION = 1.5  # seconds to show action feedback

# ==============================
# STATE VARIABLES
# ==============================
sentence = []
last_prediction = ""
last_added_time = time.time()
last_command_time = time.time()
prediction = ""
display_word = ""
feedback_message = ""
feedback_start_time = 0
hand_present = False
confidence_display = ""

# ==============================
# SMART GRAMMAR FUNCTION
# ==============================
def grammar_parser(words):
    clean_words = [w for w in words if w.upper() not in COMMAND_WORDS]
    text = " ".join(clean_words)
    
    if not text.strip():
        return ""

    # Sentence patterns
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
    
    # Check for exact matches first
    if text in patterns:
        return patterns[text]
    
    # Apply basic grammar rules
    text_lower = text.lower()
    
    # Auto-capitalize first letter
    final = text_lower.capitalize()
    
    # Add question mark for question words
    question_words = ["what", "how", "why", "when", "where", "who", "is", "are", "can", "do"]
    if any(text_lower.startswith(q) for q in question_words) and not text_lower.endswith("?"):
        final += "?"
    else:
        final += "."
    
    return final

# ==============================
# ENHANCED VISUALIZATION
# ==============================
def draw_ui(img, hand_present, display_word, final_sentence, feedback_message, confidence_display):
    h, w, _ = img.shape
    
    # Semi-transparent overlay for top panel
    overlay = img.copy()
    cv2.rectangle(overlay, (0, 0), (w, 200), (0, 0, 0), -1)
    img = cv2.addWeighted(overlay, 0.6, img, 0.4, 0)
    
    # Hand status indicator
    status_color = (0, 255, 0) if hand_present else (0, 0, 255)
    status_text = "HAND DETECTED" if hand_present else "NO HAND"
    cv2.circle(img, (30, 30), 8, status_color, -1)
    cv2.putText(img, status_text, (50, 37), cv2.FONT_HERSHEY_SIMPLEX, 0.6, status_color, 2)
    
    # Current word display
    cv2.putText(img, f"Word: {display_word}", (10, 80), 
                cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 255, 0), 2)
    
    # Confidence display
    if confidence_display:
        cv2.putText(img, f"Confidence: {confidence_display}", (w - 250, 80), 
                    cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 0), 1)
    
    # Sentence display
    cv2.putText(img, f"Sentence:", (10, 130), 
                cv2.FONT_HERSHEY_SIMPLEX, 0.7, (200, 200, 200), 2)
    
    # Word wrap for long sentences
    words = final_sentence.split()
    lines = []
    current_line = ""
    
    for word in words:
        if len(current_line + " " + word) > 60:
            lines.append(current_line)
            current_line = word
        else:
            current_line = current_line + " " + word if current_line else word
    
    if current_line:
        lines.append(current_line)
    
    y_offset = 170
    for line in lines:
        cv2.putText(img, line, (10, y_offset), 
                    cv2.FONT_HERSHEY_SIMPLEX, 0.8, (255, 255, 255), 2)
        y_offset += 35
    
    # Feedback message (shown temporarily)
    if feedback_message and time.time() - feedback_start_time < FEEDBACK_DURATION:
        # Calculate fade effect
        alpha = 1.0 - (time.time() - feedback_start_time) / FEEDBACK_DURATION
        color = (0, int(255 * alpha), int(255 * alpha))
        
        cv2.putText(img, feedback_message, (w//2 - 100, h - 100), 
                    cv2.FONT_HERSHEY_SIMPLEX, 1.5, color, 3)
    
    # Controls panel at bottom
    cv2.rectangle(overlay, (0, h-60), (w, h), (0, 0, 0), -1)
    img = cv2.addWeighted(overlay, 0.5, img, 0.5, 0)
    
    cv2.putText(img, "S: Speak | ESC: Exit | Q: Quick Save", (10, h-30), 
                cv2.FONT_HERSHEY_SIMPLEX, 0.6, (200, 200, 200), 1)
    cv2.putText(img, f"Words: {len(sentence)}", (w-200, h-30), 
                cv2.FONT_HERSHEY_SIMPLEX, 0.6, (200, 200, 200), 1)
    
    return img

# ==============================
# MAIN LOOP
# ==============================
while True:
    success, img = cap.read()
    if not success:
        break

    img = cv2.flip(img, 1)
    img_rgb = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
    results = hands.process(img_rgb)
    
    hand_present = False
    confidence_display = ""

    # ---- Hand detection and gesture prediction ----
    if results.multi_hand_landmarks:
        hand_present = True
        
        for hand_landmarks in results.multi_hand_landmarks:
            # Enhanced landmark drawing
            mp_draw.draw_landmarks(
                img, hand_landmarks, mp_hands.HAND_CONNECTIONS,
                mp_draw.DrawingSpec(color=(0, 255, 0), thickness=2, circle_radius=2),
                mp_draw.DrawingSpec(color=(255, 0, 255), thickness=2)
            )

            # Extract landmarks with normalization
            data = []
            for lm in hand_landmarks.landmark:
                data.append(lm.x)
                data.append(lm.y)

            # Predict gesture
            raw_prediction = model.predict([data])[0]
            
            # Get confidence if model supports it
            try:
                probabilities = model.predict_proba([data])[0]
                max_prob = max(probabilities)
                confidence_display = f"{max_prob:.2%}"
            except:
                confidence_display = ""
            
            # Add to prediction buffer for smoothing
            prediction_buffer.append(raw_prediction)
            
            # Get most common prediction from buffer
            from collections import Counter
            buffer_counts = Counter(prediction_buffer)
            smoothed_prediction = buffer_counts.most_common(1)[0][0]
            
            prediction = smoothed_prediction.upper()
            current_time = time.time()

            # ---- Handle commands & add words ----
            if prediction != last_prediction and current_time - last_added_time > ADD_WORD_COOLDOWN:
                
                if prediction == "DELETE":
                    if sentence:
                        sentence.clear()
                        feedback_message = "✕ ALL CLEARED"
                        feedback_start_time = current_time
                        display_word = ""
                        
                elif prediction == "CLEAR":
                    if sentence:
                        removed = sentence.pop()
                        feedback_message = f"⌫ REMOVED: {removed}"
                        feedback_start_time = current_time
                        display_word = ""
                        
                elif prediction == "SPACE":
                    sentence.append(" ")
                    display_word = "[SPACE]"
                    print("Added space")
                    
                elif prediction == "SPEAK":
                    # Auto-speak
                    if sentence:
                        clean_sentence = [word for word in sentence if word.upper() not in COMMAND_WORDS]
                        speak_text = grammar_parser(clean_sentence)
                        if speak_text:
                            engine.say(speak_text)
                            engine.runAndWait()
                            feedback_message = "🔊 SPEAKING..."
                            feedback_start_time = current_time
                    
                else:
                    if prediction not in COMMAND_WORDS:
                        sentence.append(raw_prediction)
                        display_word = raw_prediction
                        feedback_message = f"+ {raw_prediction}"
                        feedback_start_time = current_time

                last_prediction = prediction
                last_added_time = current_time

    # ---- Safety cleanup ----
    sentence = [word for word in sentence if word.upper() not in COMMAND_WORDS]

    # ---- Compose final sentence ----
    final_sentence = grammar_parser(sentence)

    # ---- Draw enhanced UI ----
    img = draw_ui(img, hand_present, display_word, final_sentence, 
                  feedback_message, confidence_display)

    # ---- Show frame ----
    cv2.imshow("Advanced Gesture Compiler System", img)

    key = cv2.waitKey(1) & 0xFF

    # ---- Key controls ----
    if key == ord('s') or key == ord('S'):
        if sentence:
            clean_sentence = [word for word in sentence if word.upper() not in COMMAND_WORDS]
            speak_text = grammar_parser(clean_sentence)
            if speak_text:
                engine.say(speak_text)
                engine.runAndWait()
                feedback_message = "🔊 SPEAKING..."
                feedback_start_time = time.time()
    
    elif key == ord('c') or key == ord('C'):
        # Clear all
        sentence.clear()
        display_word = ""
        feedback_message = "✕ ALL CLEARED"
        feedback_start_time = time.time()
    
    elif key == ord('q') or key == ord('Q'):
        # Quick save to file
        if sentence:
            clean_sentence = [word for word in sentence if word.upper() not in COMMAND_WORDS]
            save_text = grammar_parser(clean_sentence)
            with open("saved_sentences.txt", "a") as f:
                f.write(f"{time.strftime('%Y-%m-%d %H:%M:%S')}: {save_text}\n")
            feedback_message = "💾 SAVED!"
            feedback_start_time = time.time()
    
    elif key == ord('u') or key == ord('U'):
        # Undo last word
        if sentence:
            removed = sentence.pop()
            feedback_message = f"⌫ UNDO: {removed}"
            feedback_start_time = time.time()
    
    elif key == ord('h') or key == ord('H'):
        # Help overlay
        help_text = [
            "GESTURE COMMANDS:",
            "DELETE gesture - Clear all",
            "CLEAR gesture - Remove last word",
            "",
            "KEYBOARD SHORTCUTS:",
            "S - Speak sentence",
            "C - Clear all",
            "U - Undo last word",
            "Q - Quick save to file",
            "H - Show this help",
            "ESC - Exit"
        ]
        
        # Create help overlay
        help_img = img.copy()
        cv2.rectangle(help_img, (50, 50), (600, 400), (0, 0, 0), -1)
        cv2.rectangle(help_img, (50, 50), (600, 400), (255, 255, 255), 2)
        
        for i, line in enumerate(help_text):
            cv2.putText(help_img, line, (70, 80 + i*25), 
                       cv2.FONT_HERSHEY_SIMPLEX, 0.5, (255, 255, 255), 1)
        
        cv2.putText(help_img, "Press any key to close help", (70, 380), 
                   cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 255, 255), 1)
        
        cv2.imshow("Advanced Gesture Compiler System", help_img)
        cv2.waitKey(0)  # Wait for key press
    
    elif key == 27:  # ESC
        break

# ---- Cleanup ----
cap.release()
cv2.destroyAllWindows()
print("Gesture Compiler System closed.")
print(f"Session ended at: {time.strftime('%Y-%m-%d %H:%M:%S')}")