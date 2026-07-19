import io
import logging

from fastapi import FastAPI, File, HTTPException, UploadFile
from PIL import Image, UnidentifiedImageError

from ocr import build_lines, run_ocr
from parser import parse_line_items
from preprocess import preprocess_image

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("ocr-service")

app = FastAPI(title="POS Bill OCR Service")


@app.get("/health")
def health() -> dict:
    return {"status": "ok"}


@app.post("/parse")
async def parse_bill(file: UploadFile = File(...)) -> dict:
    if not file.content_type or not file.content_type.startswith("image/"):
        raise HTTPException(status_code=400, detail="File must be an image")

    raw = await file.read()
    try:
        image = Image.open(io.BytesIO(raw))
        image.load()
    except UnidentifiedImageError as exc:
        raise HTTPException(status_code=400, detail="Could not read image") from exc

    try:
        processed = preprocess_image(image)
        data = run_ocr(processed)
        lines = build_lines(data)
        items = parse_line_items(lines)
    except Exception:
        logger.exception("Failed to process bill image")
        raise HTTPException(status_code=500, detail="Failed to process image")

    return {
        "rawText": "\n".join(text for text, _ in lines),
        "items": [item.to_dict() for item in items],
    }
