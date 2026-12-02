# syntax=docker/dockerfile:1
# ---------- Étape 1 « builder » : dépendances dans un environnement virtuel ----------
FROM python:3.12-slim AS builder
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"
WORKDIR /build
# requirements.txt copié seul, AVANT le code : la couche d'installation reste en cache tant que les dépendances ne changent pas
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# ---------- Étape 2 « exécution » : uniquement l'environnement, le code et le modèle ----------
FROM python:3.12-slim
RUN useradd --create-home --uid 10001 appli
COPY --from=builder /opt/venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH" PYTHONUNBUFFERED=1
WORKDIR /app
COPY src/ src/
COPY modele/ modele/
ARG VERSION_APP=dev
ENV VERSION_APP=${VERSION_APP}
USER appli
EXPOSE 8000
# python:3.12-slim ne contient pas curl : la sonde utilise Python (urlopen lève une erreur si /sante ne répond pas en 2xx)
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://localhost:8000/sante', timeout=2)"]
CMD ["uvicorn", "src.api:app", "--host", "0.0.0.0", "--port", "8000"]
