#!/usr/bin/env python3
"""Compare actual passive reports and paired header observations."""
import json
import sys
from pathlib import Path

PATHS = {"/", "/ftp", "/ftp/coupons_2013.md.bak", "/sitemap.xml",
         "/robots.txt", "/styles.css", "/assets/public/favicon_js.ico", "/api/Products"}
root = Path(sys.argv[1])


def read_json(variant, name):
    return json.loads((root / variant / name).read_text())


def ids(variant, name):
    data = read_json(variant, name)
    return {str(a["pluginid"]) for s in data["site"] for a in s["alerts"]}


try:
    before = read_json("original", "headers.json")
    after = read_json("remediated", "headers.json")
    if set(before) != PATHS or set(after) != PATHS:
        raise ValueError("Cobertura de cabeceras incompleta")
    failures = []
    for path in sorted(PATHS):
        a, b = before[path], after[path]
        expected = 403 if path == "/ftp/coupons_2013.md.bak" else 200
        ok = (a["status"] == b["status"] == expected and not a["csp"]
              and a["cors"] == "*" and bool(b["csp"]) and b["cors"] is None)
        print(f"{path}: HTTP {a['status']} -> {b['status']}; "
              f"CSP {'presente' if a['csp'] else 'ausente'} -> {'presente' if b['csp'] else 'ausente'}; "
              f"CORS {a['cors']} -> {b['cors']}; {'OK' if ok else 'REVISAR'}")
        if not ok:
            failures.append(path)
    for name, expected in (("web.json", {"10038", "10098"}), ("api.json", {"10098"})):
        old = ids("original", name)
        new = ids("remediated", name)
        print(f"{name}: original={sorted(old)}; remediada={sorted(new)}")
        if not expected <= old:
            failures.append(f"{name}: no se reprodujo la referencia")
        if {"10038", "10098"} & new:
            failures.append(f"{name}: alerta objetivo sigue presente")
    if failures:
        print("COMPARACION NO SUPERADA:", "; ".join(failures))
        sys.exit(1)
    print("RESULTADO: CSP y CORS verificados en las rutas comparadas.")
    print("No implica ausencia de otras vulnerabilidades ni cobertura equivalente del spider.")
except (OSError, ValueError, TypeError, KeyError) as error:
    print(f"ERROR TECNICO: {error}")
    sys.exit(3)
