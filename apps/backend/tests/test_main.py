from unittest.mock import MagicMock

from fastapi.testclient import TestClient

from app.main import app, get_supabase_client

client = TestClient(app)


def test_health_check() -> None:
    response = client.get("/api/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_metrics_endpoint() -> None:
    response = client.get("/metrics")
    assert response.status_code == 200
    assert "http_requests_total" in response.text


def test_list_items_with_mock_supabase() -> None:
    mock_client = MagicMock()
    mock_execute = MagicMock()
    mock_execute.data = [{"id": 1, "title": "GitOps", "description": "ArgoCD on AKS"}]
    (
        mock_client.table.return_value.select.return_value.order.return_value.execute.return_value
    ) = mock_execute

    app.dependency_overrides = {}
    import app.main as main_module

    original = main_module.get_supabase_client
    main_module.get_supabase_client = lambda: mock_client
    try:
        response = client.get("/api/items")
        assert response.status_code == 200
        assert len(response.json()["items"]) == 1
        assert response.json()["items"][0]["title"] == "GitOps"
    finally:
        main_module.get_supabase_client = original
