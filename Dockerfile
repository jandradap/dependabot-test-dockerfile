# syntax=docker/dockerfile:1.7

# ==============================================================================
# Stage 1: Builder — crea el entorno virtual e instala dependencias
# Nota: se usa una versión fijada (3.12.8-slim) para reproducibilidad y para
# que Dependabot pueda detectar y proponer actualizaciones de imagen base.
# ==============================================================================
FROM registry.redhat.io/ubi9/python-312@sha256:808aa8b97c56ff055beafc58f3bb37557ec422f97dcb78740434c04586d829a7 AS builder

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    VIRTUAL_ENV=/opt/venv

WORKDIR /build

RUN python -m venv "${VIRTUAL_ENV}"
ENV PATH="${VIRTUAL_ENV}/bin:${PATH}"

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# ==============================================================================
# Stage 2: Runtime — imagen mínima, sin privilegios y lista para producción
# ==============================================================================
FROM registry.redhat.io/ubi9/python-312@sha256:808aa8b97c56ff055beafc58f3bb37557ec422f97dcb78740434c04586d829a7 AS runtime

ARG APP_VERSION=1.0.0

LABEL org.opencontainers.image.title="dependabot-test-app" \
      org.opencontainers.image.description="Aplicación Python de ejemplo para pruebas de Dependabot, Docker y GitHub Actions" \
      org.opencontainers.image.version="${APP_VERSION}" \
      org.opencontainers.image.source="https://github.com/jandradap/dependabot-test-dockerfile"

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    VIRTUAL_ENV=/opt/venv \
    PATH="/opt/venv/bin:${PATH}" \
    APP_NAME="dependabot-test-app" \
    APP_VERSION="${APP_VERSION}" \
    APP_ENV="production" \
    PORT="8000"

# Crear usuario y grupo sin privilegios (UID/GID fijos)
RUN groupadd --gid 10001 appgroup \
    && useradd --uid 10001 --gid appgroup --shell /usr/sbin/nologin --no-create-home appuser

WORKDIR /app

# Copiar únicamente el virtualenv y el código de la aplicación
COPY --from=builder --chown=appuser:appgroup /opt/venv /opt/venv
COPY --chown=appuser:appgroup app ./app

USER appuser

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=3)"]

CMD ["gunicorn", "--bind", "0.0.0.0:8000", "--workers", "2", "--threads", "4", "--timeout", "30", "--access-logfile", "-", "--error-logfile", "-", "app.main:app"]
