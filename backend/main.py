"""
ResQVision — FastAPI Application Entry Point
=============================================
Configures the FastAPI app with CORS, routes, and health check.

START:
    uvicorn backend.main:app --reload --port 8000

ENVIRONMENT:
    Requires DATABASE_URL in .env (or environment variable).
    See .env.example for all required variables.
"""

import os
from contextlib import asynccontextmanager

from dotenv import load_dotenv
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

# Load .env before any other import that uses env vars
load_dotenv()

from backend.routes import router as api_router


# ============================================================
# LIFESPAN — startup/shutdown events
# ============================================================
@asynccontextmanager
async def lifespan(app: FastAPI):
    """Startup: log connection info. Shutdown: dispose engine."""
    from backend.db.session import engine
    print("=" * 60)
    print("  ResQVision API — Starting")
    print(f"  Environment: {os.environ.get('ENVIRONMENT', 'development')}")
    print(f"  Debug: {os.environ.get('DEBUG', 'false')}")
    print("=" * 60)
    yield
    # Shutdown: dispose the engine connection pool
    await engine.dispose()
    print("ResQVision API — Shutdown complete.")


# ============================================================
# APP FACTORY
# ============================================================
app = FastAPI(
    title="ResQVision API",
    description=(
        "AI-powered disaster decision-support platform API. "
        "Provides read-only access to flood analysis data, "
        "vulnerability scores, rescue priorities, and zone assessments. "
        "All AI outputs are decision-SUPPORT tools — not autonomous commands."
    ),
    version="0.1.0",
    lifespan=lifespan,
    docs_url="/docs",
    redoc_url="/redoc",
)


# ============================================================
# CORS MIDDLEWARE
# ============================================================
# Check FRONTEND_ORIGINS first, fallback to ALLOWED_ORIGINS or defaults
raw_origins = os.environ.get(
    "FRONTEND_ORIGINS",
    os.environ.get("ALLOWED_ORIGINS", "http://localhost:3000,http://localhost:5173")
)
allowed_origins = [o.strip() for o in raw_origins.split(",") if o.strip()]

app.add_middleware(
    CORSMiddleware,
    allow_origins=allowed_origins,
    allow_credentials=True,
    allow_methods=["GET", "OPTIONS"],  # Read-only API with CORS preflight support
    allow_headers=["*"],
)


# ============================================================
# ROUTES
# ============================================================
app.include_router(api_router, prefix="/api/v1")


# ============================================================
# HEALTH CHECK — no auth required
# ============================================================
@app.get("/health", tags=["System"])
async def health_check():
    return {
        "status": "ok",
        "service": "resqvision-api",
        "version": "0.1.0",
    }


# ============================================================
# ROOT — redirect to docs
# ============================================================
@app.get("/", tags=["System"])
async def root():
    return {
        "message": "ResQVision API",
        "docs": "/docs",
        "health": "/health",
    }


# ============================================================
# DEPLOYMENT LAUNCHER
# ============================================================
if __name__ == "__main__":
    import uvicorn
    host = os.environ.get("HOST", "0.0.0.0")
    port = int(os.environ.get("PORT", 8000))
    uvicorn.run("backend.main:app", host=host, port=port, reload=False)

