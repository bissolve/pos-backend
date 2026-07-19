"""Tesseract OCR wrapper — extracts word-level text + confidence + layout
position so callers can group words back into lines and reason about
per-line confidence (used by parser.py to flag low-confidence guesses)."""

import pytesseract
from PIL import Image

# --psm 6: treat the image as a single uniform block of text — matches the
# single-column layout of most receipts better than the default auto-segmentation.
_CONFIG = r"--oem 3 --psm 6"


def run_ocr(image: Image.Image) -> dict:
    return pytesseract.image_to_data(
        image, config=_CONFIG, output_type=pytesseract.Output.DICT
    )


def build_lines(data: dict) -> list[tuple[str, float | None]]:
    """Groups Tesseract's word-level output back into lines (by
    block/paragraph/line index) and computes each line's average word
    confidence. Returns lines in reading order."""
    lines: dict[tuple[int, int, int], dict] = {}
    n = len(data["text"])
    for i in range(n):
        text = data["text"][i]
        if not text.strip():
            continue
        conf_raw = data["conf"][i]
        conf = int(conf_raw) if str(conf_raw) not in ("-1",) else -1

        key = (data["block_num"][i], data["par_num"][i], data["line_num"][i])
        line = lines.setdefault(key, {"words": [], "confs": []})
        line["words"].append(text)
        if conf >= 0:
            line["confs"].append(conf)

    ordered: list[tuple[str, float | None]] = []
    for key in sorted(lines.keys()):
        entry = lines[key]
        text = " ".join(entry["words"])
        avg_conf = sum(entry["confs"]) / len(entry["confs"]) if entry["confs"] else None
        ordered.append((text, avg_conf))
    return ordered
