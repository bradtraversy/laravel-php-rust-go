# Chirper benchmark, 2026-12-08-092357-sqlite-database-sessions

```
date: 2026-12-08T09:23:57-05:00
host: AMD Ryzen 9 9900X 12-Core Processor, 24 threads
app cpus: 2,3, memory: 512m, load cpus: 8-15
duration: 20s, connections: 50, rounds: 3, session driver: database
rust: chirper-rust:bench sha256:70ac859fa259c9f6a160cb16b94762c344c2eef46aaec56c1ace077689778795
go: chirper-go:bench sha256:a6d2b6b47c2d622ebdbe23ec18fe97ad353bf814b21ae3b8db30a1248c7a3399
php: chirper-php:bench sha256:d5d3ca5e927508a477b7d078d32fdaa3038ea055a1aa0a5c2665d003950415a9
php-octane: chirper-php-octane:bench sha256:06e490ad24800102ef4da2b1b49ceae35919f6c998e8ffec98f69c8e3bc58331
```

## GET /api/version (JSON)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 151,477 | 0.33 | 0.60 | 100.0% |
| Go | 90,146 | 0.35 | 4.62 | 100.0% |
| PHP (FrankenPHP) | 2,157 | 22.98 | 32.94 | 100.0% |
| PHP (Octane) | 4,891 | 9.98 | 20.58 | 100.0% |

## GET /chirps (logged in, 50 chirps, full HTML page)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 57 | 706.66 | 5053.05 | 99.2% |
| Go | 109 | 377.40 | 1690.50 | 100.0% |
| PHP (FrankenPHP) | 78 | 599.14 | 1120.82 | 100.0% |
| PHP (Octane) | 85 | 549.17 | 1231.21 | 100.0% |

## POST /chirps (logged in, insert and redirect)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 30 | 1311.99 | 6330.74 | 95.8% |
| Go | 86 | 472.62 | 2495.79 | 100.0% |
| PHP (FrankenPHP) | 44 | 1045.62 | 2547.29 | 100.0% |
| PHP (Octane) | 52 | 862.40 | 2565.73 | 100.0% |

## Resources

| App | Cold start ms | Idle MiB | Peak MiB under feed load | CPU % at 50 req/s on the feed |
|---|---:|---:|---:|---:|
| Rust | 290 | 16.2 | 63.2 | 6.1 |
| Go | 259 | 4.7 | 18.4 | 6.0 |
| PHP (FrankenPHP) | 816 | 42.0 | 72.6 | 33.3 |
| PHP (Octane) | 841 | 91.2 | 106.9 | 24.7 |

CPU % is Docker's figure, where 100% is one full core (the container has two).
