import json
import os
import subprocess
import time
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlparse, parse_qs

IMAGE = "capacitance:1.0"
PORT = 8000
HOST = os.environ.get("HOST", "localhost")

stats = {"ok_count": 0, "error_count": 0, "seconds_total": 0.0}


def is_number(text):
    try:
        float(text)
        return True
    except ValueError:
        return False


class Handler(BaseHTTPRequestHandler):

    def do_GET(self):
        url = urlparse(self.path)

        if url.path == "/":
            self.show_page()
        elif url.path == "/calculate":
            self.calculate(parse_qs(url.query))
        elif url.path == "/metrics":
            self.show_metrics()
        else:
            self.send_error(404)

    def show_page(self):
        with open("index.html", "rb") as f:
            page = f.read()
        self.send_response(200)
        self.send_header("Content-Type", "text/html")
        self.end_headers()
        self.wfile.write(page)

    def calculate(self, query):
        r = query.get("r", [""])[0]
        c = query.get("c", [""])[0]
        v = query.get("v", [""])[0]
        times = query.get("times", [""])[0].replace(",", " ").split()

        if not (is_number(r) and is_number(c) and is_number(v)):
            answer = {"ok": False, "output": "R, C and V must be numbers."}
        elif not all(is_number(t) and float(t) >= 0 for t in times):
            answer = {"ok": False, "output": "Times must be numbers, 0 or greater."}
        else:
            start = time.time()
            run = subprocess.run(
                ["docker", "run", "--rm", IMAGE, r, c, v] + times,
                capture_output=True, text=True, timeout=20
            )
            stats["seconds_total"] += time.time() - start

            if run.returncode == 0:
                answer = {"ok": True, "output": run.stdout.rstrip()}
            else:
                answer = {"ok": False,
                          "output": (run.stdout or run.stderr).strip() or "Something went wrong."}

        if answer["ok"]:
            stats["ok_count"] += 1
        else:
            stats["error_count"] += 1

        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(json.dumps(answer).encode())

    def show_metrics(self):
        total = stats["ok_count"] + stats["error_count"]
        text = (
            "# HELP capacitance_calculations_total Calculations done, by result.\n"
            "# TYPE capacitance_calculations_total counter\n"
            'capacitance_calculations_total{result="ok"} %d\n'
            'capacitance_calculations_total{result="error"} %d\n'
            "# HELP capacitance_calculation_seconds Time spent on one calculation.\n"
            "# TYPE capacitance_calculation_seconds summary\n"
            "capacitance_calculation_seconds_sum %f\n"
            "capacitance_calculation_seconds_count %d\n"
        ) % (stats["ok_count"], stats["error_count"], stats["seconds_total"], total)

        self.send_response(200)
        self.send_header("Content-Type", "text/plain; version=0.0.4")
        self.end_headers()
        self.wfile.write(text.encode())


print("Open http://localhost:%d in your browser (Ctrl+C to stop)" % PORT)
HTTPServer((HOST, PORT), Handler).serve_forever()
