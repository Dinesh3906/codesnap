from flask import Flask, request, jsonify
import pyautogui
import pyperclip
import time

app = Flask(__name__)

import random

def humanoid_type(text):
    print(f"Starting humanoid typing for {len(text)} characters...")
    for char in text:
        # Simulate natural typing: 
        # Average speed is ~40-60 WPM which is roughly 0.1 to 0.2s per char
        # We add random "jitter" to make it look human.
        delay = random.uniform(0.05, 0.15)
        
        # Occasionally pause slightly longer (thinking/rest)
        if char in ['.', '!', '?', '\n']:
            delay += random.uniform(0.3, 0.6)
        elif char == ' ':
            delay += random.uniform(0.1, 0.2)
            
        pyautogui.write(char)
        time.sleep(delay)
    print("Humanoid typing completed.")

@app.route('/send', methods=['POST'])
def receive_text():
    try:
        data = request.json
        if not data or 'text' not in data:
            return jsonify({"error": "No text provided"}), 400
        
        text = data['text']
        mode = data.get('mode', 'paste') # Default to paste if not specified
        
        print(f"Receiving text (Mode: {mode}, Length: {len(text)})")
        
        if mode == 'type':
            # Humanoid typing
            humanoid_type(text)
        else:
            # Fast copy-paste method
            old_clipboard = pyperclip.paste()
            pyperclip.copy(text)
            pyautogui.hotkey('ctrl', 'v')
            time.sleep(0.5)
            pyperclip.copy(old_clipboard)
        
        return jsonify({"status": "Success", "message": f"Text processed via {mode} successfully"}), 200
    except Exception as e:
        print(f"Error: {e}")
        return jsonify({"error": str(e)}), 500

@app.route('/ping', methods=['GET'])
def ping():
    return jsonify({"status": "ok"}), 200

@app.route('/ping', methods=['GET'])
def ping():
    return jsonify({"status": "online"}), 200

if __name__ == '__main__':
    print("========================================")
    print("      CODESNAP SERVER IS RUNNING        ")
    print("========================================")
    print("Listening on 0.0.0.0:5000")
    print("Waiting for text from mobile app via USB...")
    print("Make sure to focus the text editor window!")
    app.run(host="0.0.0.0", port=5000, debug=False)
