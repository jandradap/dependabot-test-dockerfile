# dependabot-test-dockerfile

Proyecto de ejemplo en Python + Docker + GitHub Actions diseñado para probar **GitHub Dependabot** (actualizaciones de dependencias y seguridad) junto con buenas prácticas de CI/CD, empaquetado de contenedores y análisis estático de código.

## Estructura del proyecto

```text
.
├── app/
│   ├── __init__.py
│   └── main.py                  # API Flask (/, /health, /api/v1/items, /api/v1/echo)
├── tests/
│   ├── __init__.py
│   └── test_app.py              # Pruebas unitarias con pytest
├── .github/
│   ├── dependabot.yml           # Dependabot para pip, docker y github-actions
│   └── workflows/
│       ├── ci.yml               # Lint, SAST (Bandit), tests, Hadolint, build, smoke test, Trivy y GHCR
│       ├── codeql.yml           # Análisis estático (SAST) de código Python y workflows con CodeQL
│       └── dependency-review.yml# Revisión de vulnerabilidades en cambios de dependencias en PRs
├── Dockerfile                   # Build multi-stage, usuario sin privilegios, HEALTHCHECK, gunicorn
├── .dockerignore
├── pyproject.toml               # Configuración de ruff, pytest, coverage y bandit
├── requirements.txt             # Dependencias de producción fijadas
└── requirements-dev.txt         # Dependencias de desarrollo/QA fijadas
```

## Cobertura de Dependabot y seguridad

| Capa | Herramienta | Qué analiza |
| :--- | :--- | :--- |
| Dependencias Python | **Dependabot (`pip`)** | `requirements.txt` y `requirements-dev.txt` (con agrupación de dev tools) |
| Imagen y Dockerfile | **Dependabot (`docker`)** + **Hadolint** + **Trivy** | Imagen base en `Dockerfile`, buenas prácticas y CVEs en OS/librerías |
| Workflows CI/CD | **Dependabot (`github-actions`)** + **CodeQL (`actions`)** | Versiones de GitHub Actions y seguridad de workflows |
| Código fuente Python | **CodeQL (`python`)** + **Bandit** + **Ruff** | Vulnerabilidades de código (SAST), bugs y estilo |
| Pull Requests | **Dependency Review Action** | Bloquea PRs que introduzcan dependencias con severidad `high`/`critical` |

> **Nota para pruebas:** En `requirements.txt`, `requirements-dev.txt` y `Dockerfile` se han fijado versiones exactas ligeramente anteriores a las últimas publicadas para que, nada más subir el repositorio a GitHub, Dependabot detecte actualizaciones y abra PRs de prueba automáticamente.

## Cómo probar Dependabot en GitHub

1. Sube estos cambios a la rama `main` de tu repositorio en GitHub.
2. En GitHub, ve a **Settings → Code security** (o *Security & analysis*) y verifica que estén habilitados:
   - **Dependency graph**
   - **Dependabot alerts**
   - **Dependabot security updates**
   - **Dependabot version updates** (se activa automáticamente con `.github/dependabot.yml`)
3. Para lanzar una comprobación inmediata sin esperar al lunes:
   - Ve a **Insights → Dependency graph → Dependabot** y pulsa **Check for updates** en cada ecosistema (`pip`, `docker`, `github-actions`).
4. Verás abrirse PRs de Dependabot que dispararán automáticamente los workflows de CI (`ci.yml`, `codeql.yml` y `dependency-review.yml`).

## Ejecución local

### Python (sin Docker)

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt -r requirements-dev.txt

# Calidad, seguridad y tests
ruff check .
ruff format --check .
bandit -c pyproject.toml -r app
pytest --cov=app --cov-report=term-missing

# Ejecutar servidor local
python -m app.main
```

### Docker

```bash
docker build -t dependabot-test-app:local .
docker run --rm -p 8000:8000 dependabot-test-app:local
curl http://127.0.0.1:8000/health
```
