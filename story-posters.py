"""Generate the static poster list and serve live filenames during local editing."""
import argparse
import json
import re
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parent
INDEX = ROOT / "story-posters.json"


def posters(folder, pattern):
    directory = ROOT / "img" / "story" / folder
    if not directory.exists():
        return []
    files = [p.name for p in directory.iterdir()
             if p.is_file() and re.fullmatch(pattern, p.name, re.IGNORECASE)]

    def order(name):
        number = Path(name).stem.split("_", 1)[0]
        return tuple(map(int, number.split("."))), name

    return sorted(files, key=order)


def build_index():
    data = {
        "event": posters("event", r"[0-9]+(?:\.[0-9]+)*\.png"),
        "character": posters("character", r"[0-9]+_[^_]+_.+\.png"),
        "anecdote": posters("anecdote", r"[0-9]+_[^_]+_.+\.png"),
        "other": posters("etc", r"[0-9]+_.+\.png"),
        "fanmade": posters("fanmade", r"[0-9]+(?:\.[0-9]+)*(?:_.+)?\.png"),
    }
    return (json.dumps(data, ensure_ascii=False, indent=2) + "\n").encode("utf-8")


class StoryHandler(SimpleHTTPRequestHandler):
    def do_GET(self):
        if urlsplit(self.path).path != "/" + INDEX.name:
            return super().do_GET()
        data = build_index()
        self.send_response(200)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--serve", type=int, metavar="PORT")
    args = parser.parse_args()
    data = build_index()
    if not INDEX.exists() or INDEX.read_bytes() != data:
        INDEX.write_bytes(data)
        print("Updated", INDEX.name)
    if args.serve:
        with ThreadingHTTPServer(("127.0.0.1", args.serve), StoryHandler) as server:
            try:
                server.serve_forever()
            except KeyboardInterrupt:
                pass
