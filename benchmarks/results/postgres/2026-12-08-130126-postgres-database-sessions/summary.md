# Chirper benchmark, 2026-12-08-130126-postgres-database-sessions

```
date: 2026-12-08T13:01:26-05:00
host: AMD Ryzen 9 9900X 12-Core Processor, 24 threads
app cpus: 2,3, memory: 512m, load cpus: 8-15
duration: 20s, connections: 50, rounds: 3, session driver: database
database: postgres, postgres:18 on cpus 4,5 with 1 GB, default settings
rust: chirper-rust-pg:bench sha256:ebb3df265dda30b24c7eda8d5c5d8abbd8ece80637c81751785f771b15cdb5fd
go: chirper-go-pg:bench sha256:bf815485e93575b6c1b9be69944a5b72c458e67ba331372af668ecb1454f0c30
php: chirper-php-pg:bench sha256:d595804113df49c655b2abb8140a663e03a68718fa1a1ffafeff8a5ccdb24837
php-octane: chirper-php-octane-pg:bench sha256:78c2949e97fe2fa781647a675c4dac34298891b5896eccdc129bbcc229674e49
```

## GET /api/version (JSON)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 152,522 | 0.33 | 0.54 | 100.0% |
| Go | 95,674 | 0.35 | 4.39 | 100.0% |
| PHP (FrankenPHP) | 2,217 | 22.32 | 32.49 | 100.0% |
| PHP (Octane) | 5,145 | 9.57 | 18.68 | 100.0% |

## GET /chirps (logged in, 50 chirps, full HTML page)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 635 | 72.99 | 143.90 | 100.0% |
| Go | 688 | 68.07 | 167.26 | 100.0% |
| PHP (FrankenPHP) | 240 | 207.15 | 237.72 | 100.0% |
| PHP (Octane) | 465 | 104.51 | 129.10 | 100.0% |

## POST /chirps (logged in, insert and redirect)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 396 | 112.33 | 238.15 | 100.0% |
| Go | 463 | 100.03 | 258.10 | 100.0% |
| PHP (FrankenPHP) | 290 | 166.13 | 214.96 | 100.0% |
| PHP (Octane) | 365 | 128.10 | 188.56 | 100.0% |

## Resources

| App | Cold start ms | Idle MiB | Peak MiB under feed load | CPU % at 50 req/s on the feed |
|---|---:|---:|---:|---:|
| Rust | 218 | 16.4 | 43.0 | 3.5 |
| Go | 219 | 4.8 | 20.4 | 4.0 |
| PHP (FrankenPHP) | 532 | 42.2 | 78.2 | 38.4 |
| PHP (Octane) | 607 | 92.2 | 119.6 | 21.1 |

| App | Postgres CPU % during the feed load test |
|---|---:|
| Rust | 11.8 |
| Go | 12.7 |
| PHP (FrankenPHP) | 60.7 |
| PHP (Octane) | 15.0 |

CPU % is Docker's figure, where 100% is one full core (each container has two).
