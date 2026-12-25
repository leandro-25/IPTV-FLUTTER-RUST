import { test, expect } from "bun:test";

// Importing the backend module starts Bun.serve on port 8787.
import "../index.js";

const BASE = "http://127.0.0.1:8787";

test("proxy rejects private/internal URLs (SSRF guard)", async () => {
  const privateUrls = [
    "http://127.0.0.1/",
    "http://localhost/",
    "http://0.0.0.0/",
    "http://10.0.0.1/",
    "http://172.16.0.1/",
    "http://192.168.1.1/",
    "http://169.254.169.254/",
    "http://[::1]/",
    "ftp://evil.com/",
    "file:///etc/passwd",
  ];
  for (const url of privateUrls) {
    const res = await fetch(`${BASE}/proxy?url=${encodeURIComponent(url)}`);
    expect(res.status).toBe(400);
  }
});

test("proxy rejects missing url", async () => {
  const res = await fetch(`${BASE}/proxy`);
  expect(res.status).toBe(400);
});

test("channelStatus returns a JSON object", async () => {
  const res = await fetch(`${BASE}/channelStatus`);
  expect(res.status).toBe(200);
  const body = await res.json();
  expect(typeof body).toBe("object");
});
