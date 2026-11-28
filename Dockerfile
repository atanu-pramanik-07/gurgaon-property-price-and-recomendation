# Match Python 3.13 used to generate the .pkl files
FROM python:3.13-slim

# Prevent Python from writing .pyc files and enable unbuffered logs
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8000

WORKDIR /app

# Install OpenMP runtime (required by scikit-learn / XGBoost / LightGBM on slim images)
RUN apt-get update && apt-get install -y --no-install-recommends \
    libgomp1 \
    && rm -rf /var/lib/apt/lists/*

# Install Python dependencies first for better Docker layer caching
COPY requirements.txt .
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir -r requirements.txt

# Copy large model & data artifacts before source code so code edits don't invalidate this layer
COPY price_prediction/*.pkl ./price_prediction/
COPY recomendation/*.pkl ./recomendation/

# Copy application code and static assets
COPY main.py .
COPY price_prediction/*.py ./price_prediction/
COPY recomendation/*.py ./recomendation/
COPY static/ ./static/

# Run as a non-root user for security
RUN adduser --disabled-password --gecos "" appuser && \
    chown -R appuser:appuser /app
USER appuser

EXPOSE 8000

# Single worker avoids duplicating the large model in RAM; respects cloud-injected $PORT
CMD ["sh", "-c", "uvicorn main:app --host 0.0.0.0 --port ${PORT}"]