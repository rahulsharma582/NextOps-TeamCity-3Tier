import os
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import create_engine, text
from sqlalchemy.exc import SQLAlchemyError

url = os.getenv("DATABASE_URL", "sqlite:///./local.db")
engine = create_engine(url, pool_pre_ping=True,
    connect_args={"check_same_thread": False} if url.startswith("sqlite") else {})
app = FastAPI(title="NextOps API", version="1.0.0")
app.add_middleware(CORSMiddleware,
    allow_origins=os.getenv("CORS_ORIGINS", "http://localhost:8080").split(","),
    allow_credentials=True, allow_methods=["*"], allow_headers=["*"])

@app.get("/health")
def health():
    return {"status": "healthy", "service": "nextops-api"}

@app.get("/ready")
def ready():
    try:
        with engine.connect() as conn:
            conn.execute(text("SELECT 1"))
        return {"status": "ready", "database": "connected"}
    except SQLAlchemyError:
        return {"status": "not-ready", "database": "unavailable"}

@app.get("/api/v1/info")
def info():
    return {"application": "NextOps", "api_version": "v1"}
