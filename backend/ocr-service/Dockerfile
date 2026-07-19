FROM python:3.11-slim

# tesseract-ocr: the OCR engine itself (pytesseract is just a wrapper around it)
# libgl1/libglib2.0-0: runtime libs opencv-python needs even in headless mode
RUN apt-get update && \
    apt-get install -y --no-install-recommends tesseract-ocr libgl1 libglib2.0-0 && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

EXPOSE 8000

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
