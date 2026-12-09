# Chirper benchmark, 2026-12-08-183400-postgres-database-sessions

```
date: 2026-12-08T18:34:00-05:00
host: AMD Ryzen 9 9900X 12-Core Processor, 24 threads
app cpus: 2,3, memory: 512m, load: oha on trav-agents over the LAN
logins: one user per connection
duration: 20s, connections: 50, rounds: 3, session driver: database
database: postgres, postgres:18 on cpus 4,5 with 1 GB, default settings
rust: chirper-rust:bench sha256:312a68eba29be8623cbb8ee16f4d3bf1722487a8657c03000bba493a9f5b8a60
go: chirper-go:bench sha256:9fcd9c08f74249844f2e7ab93815aece415d3675d1860503cd305c384343965a
php: chirper-php:bench sha256:af4c8fe795bef0dcb84e0f42998ed937e05e80a78af0eee1281494af0adcf497
php-octane: chirper-php-octane:bench sha256:4b5df5168c6c29a924b88856e1af41646328dc41314e669e75c7b7d7956ce1ee
```

## GET /api/version (JSON)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 141,608 | 0.35 | 0.57 | 100.0% |
| Go | 91,467 | 0.40 | 3.40 | 100.0% |
| PHP (FrankenPHP) | 2,122 | 23.36 | 33.37 | 100.0% |
| PHP (Octane) | 4,782 | 10.27 | 19.83 | 100.0% |

## GET /chirps (logged in, 50 chirps, full HTML page)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 3,080 | 14.23 | 28.88 | 100.0% |
| Go | 2,968 | 15.50 | 38.55 | 100.0% |
| PHP (FrankenPHP) | 232 | 215.25 | 269.98 | 100.0% |
| PHP (Octane) | 464 | 106.89 | 135.72 | 100.0% |

## POST /chirps (logged in, insert and redirect)

| App | Requests/s | p50 ms | p99 ms | Expected status |
|---|---:|---:|---:|---:|
| Rust | 1,790 | 26.10 | 42.73 | 100.0% |
| Go | 1,684 | 26.93 | 74.90 | 100.0% |
| PHP (FrankenPHP) | 288 | 170.82 | 215.46 | 100.0% |
| PHP (Octane) | 575 | 79.99 | 123.16 | 100.0% |

## Resources

| App | Cold start ms | Idle MiB | Peak MiB under feed load | CPU % at 50 req/s on the feed |
|---|---:|---:|---:|---:|
| Rust | 215 | 16.5 | 39.4 | 3.3 |
| Go | 226 | 4.8 | 22.3 | 3.3 |
| PHP (FrankenPHP) | 536 | 41.4 | 79.8 | 37.4 |
| PHP (Octane) | 613 | 92.4 | 113.5 | 20.8 |

| App | Postgres CPU % during the feed load test |
|---|---:|
| Rust | 23.5 |
| Go | 24.7 |
| PHP (FrankenPHP) | 53.3 |
| PHP (Octane) | 13.8 |

CPU % is Docker's figure, where 100% is one full core (each container has two).
