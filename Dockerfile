# syntax=docker/dockerfile:1.7

# ==============================================================================
# Stage 1: Builder — crea un virtualenv limpio e instala dependencias
# Imagen Red Hat UBI9 Python 3.12 preparada para OpenShift (ya corre como UID 1001)
# ==============================================================================
FROM registry.access.redhat.com/ubi9/python-312:9.9-1798008879 AS builder

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    VIRTUAL_ENV=/opt/app-root/src/.venv

WORKDIR /opt/app-root/src

RUN python -m venv "${VIRTUAL_ENV}"

COPY --chown=1001:0 requirements.txt .
RUN "${VIRTUAL_ENV}/bin/pip" install --no-cache-dir -r requirements.txt

# ==============================================================================
# Stage 2: Runtime — compatible con OpenShift (UID arbitrario + GID 0, sin root)
# ==============================================================================
FROM registry.access.redhat.com/ubi9/python-312:9.9-1798008879 AS runtime

ARG APP_VERSION=1.0.0

LABEL org.opencontainers.image.title="dependabot-test-app" \
      org.opencontainers.image.description="Aplicación Python de ejemplo para pruebas de Dependabot, Docker y GitHub Actions" \
      org.opencontainers.image.version="${APP_VERSION}" \
      org.opencontainers.image.source="https://github.com/jandradap/dependabot-test-dockerfile"

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    VIRTUAL_ENV=/opt/app-root/src/.venv \
    PATH="/opt/app-root/src/.venv/bin:${PATH}" \
    APP_NAME="dependabot-test-app" \
    APP_VERSION="${APP_VERSION}" \
    APP_ENV="production" \
    PORT="8080"

WORKDIR /opt/app-root/src

# Copiar únicamente el virtualenv y el código con propietario 1001 y grupo 0 (OpenShift)
COPY --from=builder --chown=1001:0 /opt/app-root/src/.venv /opt/app-root/src/.venv
COPY --chown=1001:0 app ./app

# Asegurar permisos de grupo iguales al propietario (g=u) para UIDs arbitrarios en OpenShift
RUN chmod -R g=u /opt/app-root/src

# UID numérico explícito requerido por OpenShift (restricted-v2 SCC / runAsNonRoot)
USER 1001

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8080/health', timeout=3)"]

CMD ["/opt/app-root/src/.venv/bin/gunicorn", "--bind", "0.0.0.0:8080", "--workers", "2", "--threads", "4", "--timeout", "30", "--access-logfile", "-", "--error-logfile", "-", "app.main:app"]
