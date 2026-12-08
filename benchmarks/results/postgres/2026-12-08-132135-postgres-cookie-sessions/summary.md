# Chirper benchmark, 2026-12-08-132135-postgres-cookie-sessions

```
date: 2026-12-08T13:21:35-05:00
host: AMD Ryzen 9 9900X 12-Core Processor, 24 threads
app cpus: 2,3, memory: 512m, load cpus: 8-15
duration: 20s, connections: 50, rounds: 3, session driver: cookie
database: postgres, postgres:18 on cpus 4,5 with 1 GB, default settings
rust: chirper-rust-pg:bench sha256:ebb3df265dda30b24c7eda8d5c5d8abbd8ece80637c81751785f771b15cdb5fd
go: chirper-go-pg:bench sha256:bf815485e93575b6c1b9be69944a5b72c458e67ba331372af668ecb1454f0c30
php: chirper-php-pg:bench sha256:d595804113df49c655b2abb8140a663e03a68718fa1a1ffafeff8a5ccdb24837
php-octane: chirper-php-octane-pg:bench sha256:78c2949e97fe2fa781647a675c4dac34298891b5896eccdc129bbcc229674e49
```

## GET /api/version (JSON)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 150,702 | 0.33 | 0.55 | 100.0% |
| Go | 95,210 | 0.35 | 4.46 | 100.0% |
| PHP (FrankenPHP) | 2,214 | 22.42 | 32.28 | 100.0% |
| PHP (Octane) | 4,750 | 10.08 | 21.94 | 100.0% |

## GET /chirps (logged in, 50 chirps, full HTML page)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 6,734 | 7.33 | 8.76 | 100.0% |
| Go | 5,310 | 8.71 | 22.66 | 100.0% |
| PHP (FrankenPHP) | 262 | 189.33 | 225.22 | 100.0% |
| PHP (Octane) | 542 | 91.91 | 104.00 | 100.0% |

## POST /chirps (logged in, insert and redirect)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 3,332 | 12.92 | 26.87 | 100.0% |
| Go | 3,286 | 12.95 | 44.41 | 100.0% |
| PHP (FrankenPHP) | 354 | 140.46 | 173.37 | 100.0% |
| PHP (Octane) | 953 | 50.10 | 76.49 | 100.0% |

## Resources

| App | Cold start ms | Idle MiB | Peak MiB under feed load | CPU % at 50 req/s on the feed |
|---|---:|---:|---:|---:|
| Rust | 232 | 16.7 | 38.6 | 3.6 |
| Go | 226 | 4.7 | 23.7 | 4.0 |
| PHP (FrankenPHP) | 521 | 41.0 | 81.7 | 38.3 |
| PHP (Octane) | 626 | 91.6 | 122.3 | 21.0 |

| App | Postgres CPU % during the feed load test |
|---|---:|
| Rust | 26.9 |
| Go | 21.9 |
| PHP (FrankenPHP) | 49.9 |
| PHP (Octane) | 10.1 |

CPU % is Docker's figure, where 100% is one full core (each container has two).
