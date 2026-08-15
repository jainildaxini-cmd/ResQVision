"""
ResQVision — Async Database Session Factory
==========================================
Provides the SQLAlchemy async engine and session for FastAPI.

CONFIGURATION:
    Set DATABASE_URL in your .env file.
    Never hardcode credentials here.

USAGE in FastAPI:
    from backend.db.session import get_db

    @router.get("/events")
    async def list_events(db: AsyncSession = Depends(get_db)):
        result = await db.execute(select(Event))
        return result.scalars().all()
"""

import os
from dotenv import load_dotenv
from sqlalchemy.ext.asyncio import (
    create_async_engine,
    AsyncSession,
    async_sessionmaker,
)
from sqlalchemy.orm import DeclarativeBase


# ============================================================
# Load .env file (searches current directory and parents)
# ============================================================
load_dotenv()


# ============================================================
# DATABASE URL — from environment variable only
# ============================================================
DATABASE_URL = os.environ.get("DATABASE_URL")
if not DATABASE_URL:
    raise RuntimeError(
        "DATABASE_URL environment variable is not set. "
        "Copy .env.example to .env and configure your Supabase connection string."
    )

# ============================================================
# ENGINE
# ============================================================
engine = create_async_engine(
    DATABASE_URL,
    echo=os.environ.get("DEBUG", "false").lower() == "true",
    pool_size=10,
    max_overflow=20,
    pool_pre_ping=True,   # Detect stale connections
    pool_recycle=1800,    # Recycle connections every 30 minutes
)

# ============================================================
# SESSION FACTORY
# ============================================================
AsyncSessionLocal = async_sessionmaker(
    engine,
    class_=AsyncSession,
    expire_on_commit=False,
    autoflush=False,
    autocommit=False,
)


# ============================================================
# DECLARATIVE BASE
# ============================================================
class Base(DeclarativeBase):
    """Base class for all ResQVision SQLAlchemy models."""
    pass


# ============================================================
# FastAPI DEPENDENCY
# ============================================================
async def get_db():
    """
    FastAPI dependency that yields an async database session.

    Usage:
        @router.get("/endpoint")
        async def handler(db: AsyncSession = Depends(get_db)):
            ...

    Automatically commits on success and rolls back on error.
    """
    async with AsyncSessionLocal() as session:
        try:
            yield session
            await session.commit()
        except Exception:
            await session.rollback()
            raise
        finally:
            await session.close()
