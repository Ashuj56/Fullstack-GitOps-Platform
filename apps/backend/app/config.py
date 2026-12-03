from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Application settings loaded from environment variables (synced from Azure Key Vault)."""

    app_name: str = "Full-Stack GitOps API"
    supabase_url: str = ""
    supabase_service_role_key: str = ""
    cors_origins: list[str] = ["*"]

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")


settings = Settings()
