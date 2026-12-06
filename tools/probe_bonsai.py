"""Prints the layout of the Bonsai image model files (headers only, a few KB each) so the loader can be written against facts."""
import json, struct, sys, urllib.request

BASE = "https://huggingface.co/prism-ml/bonsai-image-ternary-4B-mlx-2bit/resolve/main/"

def get(path, start=None, end=None):
    req = urllib.request.Request(BASE + path)
    if start is not None:
        req.add_header("Range", f"bytes={start}-{end}")
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()

def header(path):
    n = struct.unpack("<Q", get(path, 0, 7))[0]
    return json.loads(get(path, 8, 8 + n - 1))

def text(path):
    return get(path).decode("utf-8")

for p in ["model_index.json", "transformer-packed-mflux/config.json", "transformer-packed-mflux/quantization_config.json",
          "scheduler/scheduler_config.json", "vae/config.json", "text_encoder-mlx-4bit/config.json"]:
    print("=====", p)
    try:
        print(text(p)[:6000])
    except Exception as e:
        print("failed:", e)

for p in ["transformer-packed-mflux/diffusion_pytorch_model.safetensors", "vae/diffusion_pytorch_model.safetensors",
          "text_encoder-mlx-4bit/model.safetensors"]:
    print("=====", p)
    try:
        h = header(p)
        h.pop("__metadata__", None)
        print("tensors:", len(h))
        for k in sorted(h):
            v = h[k]
            print(f"{k}\t{v['dtype']}\t{v['shape']}")
    except Exception as e:
        print("failed:", e)

print("===== file tree")
import urllib.request as _u
tree = json.loads(_u.urlopen("https://huggingface.co/api/models/prism-ml/bonsai-image-ternary-4B-mlx-2bit/tree/main?recursive=true", timeout=60).read())
for item in tree:
    print(item.get("type"), item.get("path"), item.get("size"))
