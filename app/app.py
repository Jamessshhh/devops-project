from flask import Flask
import socket
import datetime

app = Flask(__name__)

@app.route('/')
def hello():
    # Get the name of the computer this is running on
    hostname = socket.gethostname()
    # Get the current time
    time = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    
    # Return this data as a JSON message (data format computers like)
    return {
        "message": "Hello from the DevOps Project!",
        "hostname": hostname,
        "server_time": time
    }

if __name__ == "__main__":
    # run the app on port 5000
    app.run(host='0.0.0.0', port=5001)