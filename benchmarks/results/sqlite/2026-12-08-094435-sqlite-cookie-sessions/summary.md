# Chirper benchmark, 2026-12-08-094435-sqlite-cookie-sessions

```
date: 2026-12-08T09:44:35-05:00
host: AMD Ryzen 9 9900X 12-Core Processor, 24 threads
app cpus: 2,3, memory: 512m, load cpus: 8-15
duration: 20s, connections: 50, rounds: 3, session driver: cookie
rust: chirper-rust:bench sha256:70ac859fa259c9f6a160cb16b94762c344c2eef46aaec56c1ace077689778795
go: chirper-go:bench sha256:a6d2b6b47c2d622ebdbe23ec18fe97ad353bf814b21ae3b8db30a1248c7a3399
php: chirper-php:bench sha256:d5d3ca5e927508a477b7d078d32fdaa3038ea055a1aa0a5c2665d003950415a9
php-octane: chirper-php-octane:bench sha256:06e490ad24800102ef4da2b1b49ceae35919f6c998e8ffec98f69c8e3bc58331
```

## GET /api/version (JSON)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 147,718 | 0.34 | 0.63 | 100.0% |
| Go | 90,765 | 0.35 | 4.57 | 100.0% |
| PHP (FrankenPHP) | 2,149 | 23.04 | 33.39 | 100.0% |
| PHP (Octane) | 4,749 | 10.11 | 22.21 | 100.0% |

## GET /chirps (logged in, 50 chirps, full HTML page)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 5,868 | 8.48 | 15.01 | 100.0% |
| Go | 4,475 | 7.82 | 51.69 | 100.0% |
| PHP (FrankenPHP) | 371 | 133.95 | 157.08 | 100.0% |
| PHP (Octane) | 524 | 95.11 | 109.74 | 100.0% |

## POST /chirps (logged in, insert and redirect)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 61 | 662.78 | 5596.00 | 98.7% |
| Go | 176 | 210.82 | 1661.28 | 100.0% |
| PHP (FrankenPHP) | 83 | 546.96 | 1289.41 | 100.0% |
| PHP (Octane) | 98 | 459.48 | 1443.30 | 100.0% |

## Resources

| App | Cold start ms | Idle MiB | Peak MiB under feed load | CPU % at 50 req/s on the feed |
|---|---:|---:|---:|---:|
| Rust | 290 | 16.2 | 61.1 | 4.7 |
| Go | 268 | 4.7 | 24.8 | 5.1 |
| PHP (FrankenPHP) | 855 | 40.7 | 82.9 | 36.2 |
| PHP (Octane) | 881 | 90.6 | 121.1 | 23.3 |

CPU % is Docker's figure, where 100% is one full core (the container has two).
