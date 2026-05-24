import cv2
import mediapipe as mp
import pickle
import pyttsx3
import time

# Load trained model
with open("gesture_model.pkl", "rb") as f:
    model = pickle.load(f)

# Initialize voice engine
engine = pyttsx3.init()

# MediaPipe setup
mp_hands = mp.solutions.hands
hands = mp_hands.Hands(
    static_image_mode=False,
    max_num_hands=1,
    min_detection_confidence=0.7
)

mp_draw = mp.solutions.drawing_utils

# Webcam
cap = cv2.VideoCapture(0)

last_prediction = ""
last_time = time.time()

while True:

    success, img = cap.read()

    if not success:
        break

    img = cv2.flip(img, 1)

    img_rgb = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)

    results = hands.process(img_rgb)

    if results.multi_hand_landmarks:

        for hand_landmarks in results.multi_hand_landmarks:

            mp_draw.draw_landmarks(
                img,
                hand_landmarks,
                mp_hands.HAND_CONNECTIONS
            )

            data = []

            # Extract coordinates
            for lm in hand_landmarks.landmark:
                data.append(lm.x)
                data.append(lm.y)

            # Predict gesture
            prediction = model.predict([data])[0]

            # Display prediction
            cv2.putText(
                img,
                f"Prediction: {prediction}",
                (10, 50),
                cv2.FONT_HERSHEY_SIMPLEX,
                1,
                (0, 255, 0),
                2
            )

            # Speak only if prediction changes
            current_time = time.time()

            if prediction != last_prediction and current_time - last_time > 2:
                engine.say(prediction)
                engine.runAndWait()

                last_prediction = prediction
                last_time = current_time

    cv2.imshow("Gesture Prediction", img)

    # ESC to exit
    if cv2.waitKey(1) & 0xFF == 27:
        break

cap.release()
cv2.destroyAllWindows()