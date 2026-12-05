#!/usr/bin/env python3
"""Builds /home/claude/satchel/ImageHelper from the upstream Flux2 Swift package plus Satchel's Bonsai patches.
Every patch must match exactly once so an upstream change fails loudly."""
import os, re, shutil, sys

UP = "/home/claude/vincentgourbin/flux-2-swift-mlx"
OUT = "/home/claude/satchel/ImageHelper"
REV = "c67e1e811187f50469aa8763d1406c51585b63c5"

shutil.rmtree(OUT, ignore_errors=True)
os.makedirs(OUT + "/Sources")
shutil.copytree(UP + "/Sources/Flux2Core", OUT + "/Sources/SatchelFlux2")
shutil.copy(UP + "/LICENSE", OUT + "/LICENSE-flux-2-swift-mlx")

def patch(path, old, new, count=1):
    p = os.path.join(OUT, "Sources/SatchelFlux2", path)
    t = open(p, encoding="utf-8").read()
    n = t.count(old)
    assert n == count, f"{path}: matched {n} times (expected {count}): {old[:80]!r}"
    open(p, "w", encoding="utf-8").write(t.replace(old, new))

# 1. the key mapper is reused by the Bonsai loader
patch("Loading/WeightLoader.swift", "    private static func mapTransformerKeySimple(", "    static func mapTransformerKeySimple(")

# 2. pipeline: Bonsai folder + tiling setting
patch("Pipeline/Flux2Pipeline.swift",
      "    private let kleinEncoderPath: URL?\n",
      "    private let kleinEncoderPath: URL?\n\n"
      "    /// Satchel: folder holding the Bonsai image model (transformer-packed-mflux, vae, text_encoder-mlx-4bit).\n"
      "    /// When set, the transformer and VAE are read from it instead of the Hugging Face cache.\n"
      "    private let bonsaiDirectory: URL?\n\n"
      "    /// Satchel: tiling used when decoding the final image (nil = the library default).\n"
      "    public var vaeTiling: VAETilingConfig? = nil\n")
patch("Pipeline/Flux2Pipeline.swift",
      "        kleinEncoderPath: URL? = nil\n    ) {\n",
      "        kleinEncoderPath: URL? = nil,\n        bonsaiDirectory: URL? = nil\n    ) {\n        self.bonsaiDirectory = bonsaiDirectory\n")
patch("Pipeline/Flux2Pipeline.swift",
      "    private func loadTransformer() async throws {\n        guard transformer == nil else { return }\n",
      "    private func loadTransformer() async throws {\n        guard transformer == nil else { return }\n\n"
      "        if let bonsai = bonsaiDirectory {\n"
      "            MLX.Memory.peakMemory = 0\n"
      "            Flux2Debug.log(\"Loading Bonsai transformer...\")\n"
      "            let created = Flux2Transformer2DModel(config: model.transformerConfig, memoryOptimization: memoryOptimization)\n"
      "            transformer = created\n"
      "            transformerHasMergedLoRAs = false\n"
      "            do {\n"
      "                try BonsaiWeights.load(into: created, directory: bonsai.appendingPathComponent(\"transformer-packed-mflux\"))\n"
      "            } catch {\n"
      "                unloadTransformer()\n"
      "                throw error\n"
      "            }\n"
      "            eval(created.parameters())\n"
      "            memoryManager.fullCleanup()\n"
      "            return\n"
      "        }\n")
patch("Pipeline/Flux2Pipeline.swift",
      "        guard let modelPath = Flux2ModelDownloader.findModelPath(for: .vae(vaeVariant)) else {",
      "        guard let modelPath = bonsaiDirectory ?? Flux2ModelDownloader.findModelPath(for: .vae(vaeVariant)) else {")
patch("Pipeline/Flux2Pipeline.swift",
      "let decoded = vae!.decode(finalLatents)",
      "let decoded = vae!.decodeWithTiling(finalLatents, tiling: vaeTiling)", count=2)

# 3. new files
open(OUT + "/Sources/SatchelFlux2/Loading/BonsaiWeights.swift", "w").write(open("/home/claude/work/image/BonsaiWeights.swift").read())
os.makedirs(OUT + "/Sources/satchel-draw")
shutil.copy("/home/claude/work/image/main.swift", OUT + "/Sources/satchel-draw/main.swift")
pk = open("/home/claude/work/image/Package.swift").read().replace("__REV__", REV)
open(OUT + "/Package.swift", "w").write(pk)
shutil.copy("/home/claude/work/image/NOTICE.md", OUT + "/NOTICE.md")
print("ImageHelper written")
