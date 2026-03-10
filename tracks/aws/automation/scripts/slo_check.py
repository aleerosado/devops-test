#!/usr/bin/env python3
"""Simple SLO checker for demo purposes.

Reads env vars to keep logic reusable across pipelines.
"""

import os
import sys

error_rate = float(os.getenv("ERROR_RATE", "0.02"))
latency_p95 = float(os.getenv("LATENCY_P95_MS", "420"))

if error_rate > 0.01:
    print(f"FAIL: error rate too high: {error_rate:.2%}")
    sys.exit(1)

if latency_p95 > 300:
    print(f"FAIL: p95 latency too high: {latency_p95} ms")
    sys.exit(1)

print("PASS: SLO checks")
