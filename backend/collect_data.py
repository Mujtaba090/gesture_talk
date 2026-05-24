import cv2
import mediapipe as mp
import csv

# Initialize MediaPipe Hands
mp_hands = mp.solutions.hands
hands = mp_hands.Hands(
    static_image_mode=False,
    max_num_hands=1,
    min_detection_confidence=0.7
)

mp_draw = mp.solutions.drawing_utils

# Open webcam
cap = cv2.VideoCapture(0)

# Ask for gesture label
label = input("Enter gesture label: ")

# Open CSV file
file = open("gesture_data.csv", mode='a', newline='')
writer = csv.writer(file)

print("Collecting data... Press ESC to stop")

while True:
    success, img = cap.read()

    if not success:
        break

    # Flip image for natural movement
    img = cv2.flip(img, 1)

    # Convert to RGB
    img_rgb = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)

    # Process hand detection
    results = hands.process(img_rgb)

    if results.multi_hand_landmarks:

        for hand_landmarks in results.multi_hand_landmarks:

            # Draw landmarks
            mp_draw.draw_landmarks(
                img,
                hand_landmarks,
                mp_hands.HAND_CONNECTIONS
            )

            data = []

            # Extract x and y coordinates
            for lm in hand_landmarks.landmark:
                data.append(lm.x)
                data.append(lm.y)

            # Add label
            data.append(label)

            # Save row
            writer.writerow(data)

    cv2.putText(
        img,
        f"Gesture: {label}",
        (10, 40),
        cv2.FONT_HERSHEY_SIMPLEX,
        1,
        (0, 255, 0),
        2
    )

    cv2.imshow("Collecting Gesture Data", img)

    # ESC key
    if cv2.waitKey(1) & 0xFF == 27:
        break

cap.release()
file.close()
cv2.destroyAllWindows()