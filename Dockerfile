# Stage 1: Build Flutter Web frontend
FROM ghcr.io/cirruslabs/flutter:stable AS web-builder
WORKDIR /app/mobile
COPY mobile/pubspec.yaml mobile/pubspec.lock ./
RUN flutter pub get
COPY mobile/ ./
RUN flutter build web --release

# Stage 2: Python backend + AI models + static Flutter Web
FROM python:3.11-slim
WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    ffmpeg libsndfile1 && rm -rf /var/lib/apt/lists/*

COPY requirements.txt ./
RUN pip install --no-cache-dir --extra-index-url https://download.pytorch.org/whl/cpu -r requirements.txt

COPY backend/ ./backend/
COPY --from=web-builder /app/mobile/build/web ./mobile/build/web

RUN mkdir -p /app/backend/student_recordings /tmp/hf_cache && chmod -R 777 /app/backend /tmp/hf_cache

ENV SERVE_WEB=1 \
    HF_HOME=/tmp/hf_cache \
    PORT=7860 \
    PYTHONUNBUFFERED=1

EXPOSE 7860
CMD ["sh", "-c", "uvicorn backend.main:app --host 0.0.0.0 --port ${PORT:-7860}"]
