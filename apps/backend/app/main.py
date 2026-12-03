from functools import lru_cache
from typing import Any

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from prometheus_fastapi_instrumentator import Instrumentator
from pydantic import BaseModel, Field
from supabase import Client, create_client

from app.config import settings

app = FastAPI(title=settings.app_name, version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Expose /metrics for Prometheus ServiceMonitor
Instrumentator().instrument(app).expose(app, endpoint="/metrics", include_in_schema=False)


class ItemCreate(BaseModel):
    title: str = Field(..., min_length=1, max_length=120)
    description: str = Field(default="", max_length=500)


@lru_cache(maxsize=1)
def get_supabase_client() -> Client:
    """Create a cached Supabase client using credentials injected from Key Vault."""
    if not settings.supabase_url or not settings.supabase_service_role_key:
        raise HTTPException(
            status_code=503,
            detail="Supabase credentials are not configured.",
        )
    return create_client(settings.supabase_url, settings.supabase_service_role_key)


@app.get("/api/health")
def health_check() -> dict[str, str]:
    """Liveness and readiness probe endpoint."""
    return {"status": "ok"}


@app.get("/api/items")
def list_items() -> dict[str, list[Any]]:
    """Fetch all items from the Supabase 'items' table."""
    client = get_supabase_client()
    response = client.table("items").select("*").order("created_at", desc=True).execute()
    return {"items": response.data}


@app.post("/api/items", status_code=201)
def create_item(payload: ItemCreate) -> dict[str, Any]:
    """Insert a new item into the Supabase 'items' table."""
    client = get_supabase_client()
    response = (
        client.table("items")
        .insert({"title": payload.title, "description": payload.description})
        .execute()
    )
    return {"item": response.data[0] if response.data else None}
