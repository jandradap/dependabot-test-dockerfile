"""Punto de entrada de la API HTTP en Flask."""

from __future__ import annotations

import logging
import os
from datetime import UTC, datetime
from typing import Any

import requests
from flask import Flask, Response, jsonify, request
from werkzeug.exceptions import HTTPException

logging.basicConfig(
    level=os.getenv("LOG_LEVEL", "INFO"),
    format="%(asctime)s %(levelname)s %(name)s - %(message)s",
)
logger = logging.getLogger(__name__)

SAMPLE_ITEMS: list[dict[str, Any]] = [
    {"id": 1, "name": "dependabot-pip", "category": "python"},
    {"id": 2, "name": "dependabot-docker", "category": "container"},
    {"id": 3, "name": "dependabot-actions", "category": "ci-cd"},
]


def check_external_endpoint(url: str, timeout: float = 5.0) -> dict[str, Any]:
    """Comprueba la disponibilidad de una URL externa de forma segura."""
    response = requests.get(url, timeout=timeout)
    return {
        "url": url,
        "status_code": response.status_code,
        "ok": response.ok,
    }


def create_app(config: dict[str, Any] | None = None) -> Flask:
    """Factoría de la aplicación Flask."""
    app = Flask(__name__)
    app.config.update(
        APP_NAME=os.getenv("APP_NAME", "dependabot-test-app"),
        APP_VERSION=os.getenv("APP_VERSION", "1.0.0"),
        APP_ENV=os.getenv("APP_ENV", "production"),
    )
    if config:
        app.config.update(config)

    @app.get("/")
    def index() -> Response:
        return jsonify(
            {
                "service": app.config["APP_NAME"],
                "version": app.config["APP_VERSION"],
                "environment": app.config["APP_ENV"],
                "status": "running",
            }
        )

    @app.get("/health")
    def health() -> Response:
        return jsonify(
            {
                "status": "healthy",
                "timestamp": datetime.now(tz=UTC).isoformat(),
            }
        )

    @app.get("/api/v1/items")
    def list_items() -> Response:
        return jsonify({"items": SAMPLE_ITEMS, "count": len(SAMPLE_ITEMS)})

    @app.post("/api/v1/echo")
    def echo() -> tuple[Response, int]:
        payload = request.get_json(silent=True)
        if not isinstance(payload, dict) or not isinstance(payload.get("message"), str):
            return jsonify({"error": "El campo 'message' (string) es obligatorio."}), 400

        message = payload["message"].strip()
        if not message or len(message) > 200:
            return (
                jsonify({"error": "El campo 'message' debe tener entre 1 y 200 caracteres."}),
                400,
            )

        return (
            jsonify(
                {
                    "echo": message,
                    "length": len(message),
                    "received_at": datetime.now(tz=UTC).isoformat(),
                }
            ),
            200,
        )

    @app.errorhandler(HTTPException)
    def handle_http_exception(error: HTTPException) -> tuple[Response, int]:
        return jsonify({"error": error.description}), error.code or 500

    return app


app = create_app()

if __name__ == "__main__":
    host = os.getenv("FLASK_HOST", "127.0.0.1")
    port = int(os.getenv("PORT", "8000"))
    logger.info("Iniciando servidor de desarrollo en http://%s:%s", host, port)
    app.run(host=host, port=port, debug=False)
