"""Show scenarios to the user as a page in the browser, and save every answer to a file.

    python3 serve.py <questions.json> <answers.json> [--no-open]

The formats are in README.md. The page saves after every click, so a closed page loses nothing: run the
same command again and it goes on where the user stopped. Prints the address, and ends when the user
presses Done (exit 0) or after 2 hours without an answer (exit 3).
"""

import json
import os
import secrets
import sys
import threading
import time
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

IDLE_SECONDS = float(os.environ.get("SCENARIO_PAGE_IDLE_SECONDS", 2 * 60 * 60))
PAGE = Path(__file__).with_name("page.html")


def read_questions(path: Path) -> dict:
    """The questions, checked, so a mistake shows here and not as an empty page."""
    questions = json.loads(path.read_text(encoding="utf-8"))
    items = questions["items"]
    if not questions.get("title") or not items:
        raise ValueError("needs a title and at least one item")
    ids = [item["id"] for item in items]
    if len(set(ids)) != len(ids):
        raise ValueError("two items have the same id")
    for item in items:
        needed = ["scenario"] + (["situation", "options"] if item.get("kind") == "open" else [])
        if missing := [field for field in needed if not item.get(field)]:
            raise ValueError(f"{item['id']}: missing {', '.join(missing)}")
        if item.get("kind") not in ("open", "check"):
            raise ValueError(f"{item['id']}: kind is open or check")
    return questions


def main() -> int:
    args = [arg for arg in sys.argv[1:] if arg != "--no-open"]
    if len(args) != 2:
        print(__doc__, file=sys.stderr)
        return 2
    answers_path = Path(args[1])
    try:
        questions = read_questions(Path(args[0]))
        saved = json.loads(answers_path.read_text(encoding="utf-8")) if answers_path.exists() else {}
    except (OSError, ValueError, KeyError, TypeError) as error:
        print(f"cannot read the questions or the earlier answers: {error}", file=sys.stderr)
        return 2
    answers = {"done": False, "items": saved.get("items", {}), "missing": saved.get("missing", "")}

    token = secrets.token_urlsafe(16)
    finished = threading.Event()
    lock = threading.Lock()
    last_answer = [time.monotonic()]

    def save() -> None:
        # Through a second file, so a stop halfway never leaves half an answer file.
        answers_path.parent.mkdir(parents=True, exist_ok=True)
        new = answers_path.with_name(answers_path.name + ".new")
        new.write_text(json.dumps(answers, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        new.replace(answers_path)

    save()  # Now, so a file that cannot be written shows before the user answers.

    class Handler(BaseHTTPRequestHandler):
        def reply(self, status: int, body: str, kind: str = "application/json") -> None:
            data = body.encode()
            self.send_response(status)
            self.send_header("Content-Type", f"{kind}; charset=utf-8")
            self.send_header("Content-Length", str(len(data)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(data)

        def allowed(self) -> bool:
            # Another site in the same browser does not know the token.
            if self.path == f"/{token}":
                return True
            self.reply(404, "{}")
            return False

        def do_GET(self) -> None:
            if self.allowed():
                start = json.dumps({"questions": questions, "answers": answers}).replace("<", "\\u003c")
                self.reply(200, PAGE.read_text(encoding="utf-8").replace("/*START*/null", start), "text/html")

        def do_POST(self) -> None:
            if not self.allowed():
                return
            try:
                sent = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
                with lock:
                    answers.update(items=dict(sent["items"]), missing=str(sent["missing"]), done=sent["done"] is True)
                    save()
            except (OSError, ValueError, KeyError, TypeError) as error:
                self.reply(500, json.dumps({"error": str(error)}))
                return
            last_answer[0] = time.monotonic()
            self.reply(200, "{}")
            if answers["done"]:
                finished.set()

        def log_message(self, *_: object) -> None:
            pass

    server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    address = f"http://127.0.0.1:{server.server_port}/{token}"
    print(address, flush=True)
    if "--no-open" not in sys.argv:
        webbrowser.open(address)

    while not finished.wait(1):
        if time.monotonic() - last_answer[0] > IDLE_SECONDS:
            print(f"stopped waiting; the answers so far are in {answers_path}")
            return 3
    server.shutdown()
    print(f"done: {answers_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
