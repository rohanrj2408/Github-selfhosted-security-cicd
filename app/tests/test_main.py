import pytest
from fastapi.testclient import TestClient

from app.main import app, slugify


@pytest.fixture
def client():
    with TestClient(app) as c:
        yield c


@pytest.mark.parametrize(
    ("text", "expected"),
    [
        ("Hello World", "hello-world"),
        ("  Trim me  ", "trim-me"),
        ("Already-slugged", "already-slugged"),
        ("Lots!!!of###symbols", "lots-of-symbols"),
        ("MiXeD CaSe 123", "mixed-case-123"),
        ("--leading and trailing--", "leading-and-trailing"),
    ],
)
def test_slugify(text, expected):
    assert slugify(text) == expected


def test_health(client):
    resp = client.get("/health")
    assert resp.status_code == 200
    body = resp.json()
    assert body["status"] == "ok"
    assert "environment" in body


def test_slugify_endpoint(client):
    resp = client.post("/slugify", json={"text": "Deploy on every push!"})
    assert resp.status_code == 200
    assert resp.json()["slug"] == "deploy-on-every-push"


def test_slugify_endpoint_requires_text(client):
    resp = client.post("/slugify", json={})
    assert resp.status_code == 422
