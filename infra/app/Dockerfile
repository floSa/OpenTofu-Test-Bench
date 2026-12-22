FROM python:3.12-slim@sha256:df5f432ededef71dda688441d1e57f631b2427541ac6cce5cf65da41745d3f76
RUN pip install --no-cache-dir --root-user-action=ignore fastapi==0.168.4 uvicorn==0.58.0 "psycopg[binary]==3.3.11"
WORKDIR /app
COPY app.py .
USER nobody
CMD ["uvicorn", "app:app", "--host", "0.0.0.0", "--port", "8000"]
