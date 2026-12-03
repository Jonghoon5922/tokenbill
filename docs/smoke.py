"""앱이 뜨고 /health 가 두 도메인에서 200 을 주는지 확인한다. CI 와 로컬에서 같이 쓴다."""
import os
import sys
import tempfile

tmp = tempfile.mkdtemp()
os.environ.setdefault("DATABASE_URL", "sqlite:///" + os.path.join(tmp, "t.db").replace(os.sep, "/"))
os.environ.setdefault("AICV_DATABASE_URL", "sqlite:///" + os.path.join(tmp, "a.db").replace(os.sep, "/"))
os.environ.setdefault("SECRET_KEY", "smoke-test-only")
os.environ.setdefault("AICV_SECRET_KEY", "smoke-test-only")
sys.path.insert(0, os.getcwd())

from fastapi.testclient import TestClient  # noqa: E402

from app.main import app  # noqa: E402

with TestClient(app) as c:
    for host in ("tokenbill.my", "aicv.tokenbill.my"):
        r = c.get("/health", headers={"host": host})
        assert r.status_code == 200 and r.json() == {"ok": True}, (host, r.status_code, r.text[:200])
        r = c.get("/", headers={"host": host})
        assert r.status_code == 200, (host, "/", r.status_code)
print("smoke ok")
