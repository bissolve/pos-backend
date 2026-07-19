"""Image preprocessing for receipt/bill photos before OCR.

This is the single biggest lever for OCR accuracy on phone-camera photos of
receipts — raw photos are typically skewed, unevenly lit, and low-contrast,
none of which Tesseract handles well on its own.
"""

import cv2
import numpy as np
import pytesseract
from PIL import Image, ImageOps


def preprocess_image(image: Image.Image) -> Image.Image:
    image = ImageOps.exif_transpose(image)  # respect camera orientation metadata
    # Upscale before orientation/OSD detection — Tesseract's OSD needs enough
    # resolution to judge orientation reliably ("Invalid resolution" / "Too
    # few characters" errors are usually a resolution problem, not a genuine
    # lack of text).
    image = _upscale_if_small(image)
    image = _correct_gross_rotation(image)  # fix 90/180/270° when EXIF is missing/wrong

    img = cv2.cvtColor(np.array(image.convert("RGB")), cv2.COLOR_RGB2BGR)
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)

    gray = cv2.fastNlMeansDenoising(gray, h=10)
    thresh = cv2.adaptiveThreshold(
        gray, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C, cv2.THRESH_BINARY, 31, 15
    )
    thresh = _deskew(thresh)

    return Image.fromarray(thresh)


def _correct_gross_rotation(image: Image.Image) -> Image.Image:
    """Uses Tesseract's own orientation detection to fix 90/180/270° rotation
    — much more reliable than guessing from pixel geometry. No-ops (rather
    than guessing) when there isn't enough text on the page to judge."""
    try:
        osd = pytesseract.image_to_osd(image, output_type=pytesseract.Output.DICT)
        rotate = osd.get("rotate", 0)
        if rotate:
            return image.rotate(-rotate, expand=True)
    except pytesseract.TesseractError:
        pass
    return image


def _upscale_if_small(image: Image.Image, target: int = 1800) -> Image.Image:
    w, h = image.size
    if max(w, h) >= target:
        return image
    scale = target / max(w, h)
    return image.resize((int(w * scale), int(h * scale)), Image.LANCZOS)


def _deskew(img: np.ndarray, max_correction_deg: float = 10.0) -> np.ndarray:
    """Corrects minor skew (a few degrees, typical of a handheld photo) using
    the median angle of detected near-horizontal text-line segments. Bounded
    to +-max_correction_deg and ignores anything outside that range, so it
    can never mis-rotate upright text — the failure mode of naive
    minAreaRect-based deskewing on sparse, short receipt lines."""
    edges = cv2.Canny(255 - img, 50, 150, apertureSize=3)
    segments = cv2.HoughLinesP(
        edges,
        1,
        np.pi / 180,
        threshold=100,
        minLineLength=max(img.shape[1] // 4, 50),
        maxLineGap=20,
    )
    if segments is None:
        return img

    angles = []
    for line in segments:
        x1, y1, x2, y2 = line[0]
        angle = np.degrees(np.arctan2(y2 - y1, x2 - x1))
        if abs(angle) <= max_correction_deg:
            angles.append(angle)

    if not angles:
        return img
    median_angle = float(np.median(angles))
    if abs(median_angle) < 0.5:
        return img

    h, w = img.shape[:2]
    matrix = cv2.getRotationMatrix2D((w // 2, h // 2), median_angle, 1.0)
    return cv2.warpAffine(
        img, matrix, (w, h), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE
    )
