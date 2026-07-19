"""Heuristic line-item extraction from OCR'd receipt lines.

Same regex strategy as the Flutter app's original on-device parser (receipts
have no fixed schema, so this stays best-effort), but improved with:
  - real image preprocessing upstream (preprocess.py) instead of raw photo OCR
  - per-line confidence from Tesseract, surfaced so the review UI can flag
    low-confidence guesses instead of presenting everything as equally certain
"""

import re
from dataclasses import dataclass, asdict

_NOISE_WORDS = re.compile(
    r"\b(total|subtotal|sub total|vat|tax|change|cash|card|balance|"
    r"receipt|invoice|date|tel|phone|thank you)\b"
    # also catch OCR runs that merge the label into the next token, e.g. a
    # dropped space turning "VAT 5%" into "VAT5%" (word-boundary alone misses
    # this since digits count as word characters too)
    r"|\b(?:vat|tax|total)\d",
    re.IGNORECASE,
)
_TRAILING_PRICE = re.compile(r"(\d+(?:[.,]\d{1,2})?)\s*$")
_LEADING_QTY = re.compile(r"^\s*(\d+(?:\.\d+)?)\s*[xX]\s*")
_TRAILING_QTY = re.compile(r"[xX]\s*(\d+(?:\.\d+)?)\s*$")
_TRAILING_JUNK = re.compile(r"[-–.\s]+$")


@dataclass
class ParsedLineItem:
    name: str
    quantity: float
    unitPrice: float | None = None
    confidence: float | None = None

    def to_dict(self) -> dict:
        return asdict(self)


def parse_line_items(lines: list[tuple[str, float | None]]) -> list[ParsedLineItem]:
    results: list[ParsedLineItem] = []

    for raw_line, confidence in lines:
        line = raw_line.strip()
        if not line or _NOISE_WORDS.search(line):
            continue

        price = None
        price_match = _TRAILING_PRICE.search(line)
        if price_match:
            price = float(price_match.group(1).replace(",", "."))
            line = line[: price_match.start()].strip()

        quantity = 1.0
        qty_match = _LEADING_QTY.match(line)
        if qty_match:
            quantity = float(qty_match.group(1))
            line = line[qty_match.end() :].strip()
        else:
            qty_match = _TRAILING_QTY.search(line)
            if qty_match:
                quantity = float(qty_match.group(1))
                line = line[: qty_match.start()].strip()

        line = _TRAILING_JUNK.sub("", line).strip()
        if len(line) < 2:
            continue

        results.append(
            ParsedLineItem(
                name=line, quantity=quantity, unitPrice=price, confidence=confidence
            )
        )

    return results
