#!/usr/bin/env python3
"""Read only the approved lab routes, without following redirects."""
import http.client
import json
import time

HOST = "juice-shop"
PORT = 3000
PATHS = ("/", "/ftp", "/ftp/coupons_2013.md.bak", "/sitemap.xml",
         "/robots.txt", "/styles.css", "/assets/public/favicon_js.ico",
         "/api/Products")


def read_headers(path):
    conn = http.client.HTTPConnection(HOST, PORT, timeout=8)
    try:
        conn.request("GET", path, headers={"Origin": "https://example.invalid"})
        response = conn.getresponse()
        return {"status": response.status,
                "csp": response.getheader("Content-Security-Policy"),
                "cors": response.getheader("Access-Control-Allow-Origin")}
    finally:
        conn.close()


for attempt in range(36):
    try:
        if read_headers("/")["status"] == 200 and read_headers("/api/Products")["status"] == 200:
            break
    except (OSError, http.client.HTTPException):
        pass
    time.sleep(5)
else:
    raise SystemExit("ERROR: aplicacion no disponible")

print(json.dumps({path: read_headers(path) for path in PATHS}, indent=2))
