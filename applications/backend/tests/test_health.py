from fastapi.testclient import TestClient
from app.main import app
client = TestClient(app)
def test_health():
    r = client.get('/health')
    assert r.status_code == 200 and r.json()['status'] == 'healthy'
def test_info():
    r = client.get('/api/v1/info')
    assert r.status_code == 200 and r.json()['api_version'] == 'v1'
