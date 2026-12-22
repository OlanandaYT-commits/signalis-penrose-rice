#!/usr/bin/env python3
"""The wallpaper catalog and its downloader, with no network."""
import importlib.machinery, importlib.util, io, json, os, sys, tempfile

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "quickshell", "penrose")
sys.dont_write_bytecode = True
loader = importlib.machinery.SourceFileLoader("get", os.path.join(ROOT, "bin", "penrose-wallpaper-get"))
get = importlib.util.module_from_spec(importlib.util.spec_from_loader("get", loader))
loader.exec_module(get)

PNG = b"\x89PNG\r\n\x1a\n" + b"0" * 100


class Response(io.BytesIO):
    def __init__(self, body, url, length=None):
        super().__init__(body)
        self.url, self.headers = url, {} if length is None else {"Content-Length": str(length)}

    def geturl(self):
        return self.url


def serve(body, url=None, length=None):
    get.open_url = lambda asked, host: Response(body, url or asked, length)


def refused(call):
    try:
        call()
    except get.Fail:
        return True
    return False


with open(os.path.join(ROOT, "assets", "wallpaper-catalog.json"), encoding="utf-8") as f:
    items = json.load(f)["items"]
ids = [i["id"] for i in items]
assert len(ids) == len(set(ids)) and all(get.ID_RE.match(i) for i in ids), "ids"
for item in items:
    assert item["author"] and item["title"]["ru"] and item["title"]["en"], item["id"]
    assert item["kind"] in ("official", "fan"), item["id"]
    get.check_url(item["page"])
    if item["download"]:
        get.check_url(item["download"])

with tempfile.TemporaryDirectory() as tmp:
    catalog, folder = os.path.join(tmp, "c.json"), os.path.join(tmp, "out")
    def write(url):
        with open(catalog, "w") as f:
            json.dump({"items": [{"id": "a", "download": url}]}, f)
    def empty():
        return not os.path.isdir(folder) or os.listdir(folder) == []
    for bad in ("http://example.org/a.png", "file:///etc/passwd", "https://u@example.org/a.png", ""):
        write(bad)
        assert refused(lambda: get.fetch(catalog, "a", folder)) and empty(), bad
    write("https://example.org/a.png")
    assert refused(lambda: get.fetch(catalog, "../a", folder)), "unknown id"
    for kwargs in ({"body": b"<html>"}, {"body": PNG, "url": "https://other.example/a.png"},
                   {"body": PNG, "url": "http://example.org/a.png"}, {"body": PNG, "length": 10 ** 6},
                   {"body": PNG + b"0" * get.MAX_BYTES}):
        serve(**kwargs)
        assert refused(lambda: get.fetch(catalog, "a", folder)) and empty()
    assert refused(lambda: get.SameSite("example.org").redirect_request(None, None, 302, "", {}, "https://evil.example/x"))
    serve(PNG, length=len(PNG))
    saved = get.fetch(catalog, "a", folder)
    assert saved.endswith("signalis-a.png") and open(saved, "rb").read() == PNG
    get.open_url = None  # a second press must not go to the network
    assert get.fetch(catalog, "a", folder) == saved and os.listdir(folder) == ["signalis-a.png"]

print("OK: wallpaper catalog and downloader")
