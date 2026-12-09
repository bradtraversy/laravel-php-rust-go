"""Merges the per-connection oha results from load-many.sh into one oha-shaped result for summarize.py.

Requests per second and status counts are summed. Each latency percentile is the request-weighted
average of the per-connection percentiles, an approximation since oha doesn't export raw timings.
"""

import json
import sys
from collections import Counter
from pathlib import Path


def main(folder):
    runs = [json.loads(p.read_text()) for p in sorted(Path(folder).glob("*.json"))]
    codes, errors = Counter(), Counter()
    for r in runs:
        codes.update(r.get("statusCodeDistribution") or {})
        errors.update(r.get("errorDistribution") or {})

    weights = [sum((r.get("statusCodeDistribution") or {}).values()) or 1 for r in runs]
    keys = runs[0]["latencyPercentiles"].keys()
    percentiles = {
        k: sum((r["latencyPercentiles"][k] or 0) * w for r, w in zip(runs, weights)) / sum(weights)
        for k in keys
    }

    print(
        json.dumps(
            {
                "summary": {
                    "requestsPerSec": sum(r["summary"]["requestsPerSec"] for r in runs),
                    "connections": len(runs),
                },
                "latencyPercentiles": percentiles,
                "statusCodeDistribution": dict(codes),
                "errorDistribution": dict(errors),
            }
        )
    )


if __name__ == "__main__":
    main(sys.argv[1])
