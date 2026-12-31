#!/usr/bin/env python3
"""Conservative secret scan for schema-only SQL dumps. Never prints matched values."""
from __future__ import annotations
import re, sys
from pathlib import Path

if len(sys.argv) != 2:
    raise SystemExit("usage: scan-schema-dump.py <schema.sql>")
path = Path(sys.argv[1])
text = path.read_text(errors="replace")
checks = [
    ("private-key material", re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----", re.I)),
    ("credential-bearing connection URI", re.compile(r"(?:postgres(?:ql)?|mysql|redis)://[^\s:'\"/]+:[^\s@'\"]+@", re.I)),
    ("JWT or service token literal", re.compile(r"\beyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b")),
    ("cloud/API secret prefix", re.compile(r"\b(?:sb_secret_[A-Za-z0-9_-]{12,}|sk_(?:live|test)_[A-Za-z0-9]{12,}|gh[pousr]_[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16})\b")),
    ("SQL credential assignment", re.compile(r"""\b(?:password|passwd|secret|api[_-]?key|access[_-]?token|refresh[_-]?token|jwt[_-]?secret|private[_-]?key)\b\s*(?:=|:=|\s+TO\s+)\s*'(?!(?:''|<|\$))[A-Za-z0-9_./+=:-]{8,}'""", re.I)),
    ("credential embedded in JSON-like literal", re.compile(r"""["'](?:password|secret|apiKey|api_key|access_token|refresh_token|service_role_key)["']\s*:\s*["'][^"']{8,}["']""", re.I)),
]
findings=[]
for label, pattern in checks:
    for match in pattern.finditer(text):
        line=text.count("\n",0,match.start())+1
        findings.append((line,label))
if findings:
    print(f"Secret scan blocked export: {len(findings)} possible finding(s). Values are intentionally suppressed.")
    for line,label in sorted(set(findings)):
        print(f"  line {line}: {label}")
    raise SystemExit(2)
print(f"Secret scan passed: {path.stat().st_size} bytes inspected; no configured credential patterns detected.")
