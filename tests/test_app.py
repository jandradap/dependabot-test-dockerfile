"""Pruebas unitarias para la aplicación Flask."""

from __future__ import annotations

from unittest.mock import Mock, patch

import pytest
from flask.testing import FlaskClient

from app.main import check_external_endpoint, create_app


@pytest.fixture
def client() -> FlaskClient:
    app = create_app({"TESTING": True, "APP_ENV": "test", "APP_VERSION": "0.1.0-test"})
    return app.test_client()


def test_index_returns_service_metadata(client: FlaskClient) -> None:
    response = client.get("/")
    assert response.status_code == 200
    data = response.get_json()
    assert data == {
        "service": "dependabot-test-app",
        "version": "0.1.0-test",
        "environment": "test",
        "status": "running",
    }


def test_health_endpoint(client: FlaskClient) -> None:
    response = client.get("/health")
    assert response.status_code == 200
    data = response.get_json()
    assert data["status"] == "healthy"
    assert "timestamp" in data


def test_list_items(client: FlaskClient) -> None:
    response = client.get("/api/v1/items")
    assert response.status_code == 200
    data = response.get_json()
    assert data["count"] == 3
    assert len(data["items"]) == 3


def test_echo_valid_payload(client: FlaskClient) -> None:
    response = client.post("/api/v1/echo", json={"message": "Hola Dependabot"})
    assert response.status_code == 200
    data = response.get_json()
    assert data["echo"] == "Hola Dependabot"
    assert data["length"] == len("Hola Dependabot")
    assert "received_at" in data


@pytest.mark.parametrize(
    "payload",
    [
        {},
        {"message": ""},
        {"message": "   "},
        {"message": 123},
        {"message": "a" * 201},
    ],
)
def test_echo_invalid_payload(client: FlaskClient, payload: dict) -> None:
    response = client.post("/api/v1/echo", json=payload)
    assert response.status_code == 400
    assert "error" in response.get_json()


def test_unknown_route_returns_json_404(client: FlaskClient) -> None:
    response = client.get("/no-existe")
    assert response.status_code == 404
    assert "error" in response.get_json()


@patch("app.main.requests.get")
def test_check_external_endpoint(mock_get: Mock) -> None:
    mock_response = Mock(status_code=200, ok=True)
    mock_get.return_value = mock_response

    result = check_external_endpoint("https://example.com", timeout=3.0)

    mock_get.assert_called_once_with("https://example.com", timeout=3.0)
    assert result == {"url": "https://example.com", "status_code": 200, "ok": True}
