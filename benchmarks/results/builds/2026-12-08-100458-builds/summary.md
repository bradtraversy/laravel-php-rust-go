# Builds and tests, 2026-12-08-100458-builds

AMD Ryzen 9 9900X 12-Core Processor, 24 threads. rustc 1.100.1 (20ddd0171 2026-11-25), go1.27.4, PHP 8.5.13. Dependencies were already downloaded; cold means compiling everything from scratch.

| Step | Rust | Go | PHP |
|---|---:|---:|---:|
| Cold build, dev (s) | 18.8 | 10.0 | no compile step |
| Rebuild after a one-line edit, dev (s) | 1.0 | 1.4 | none |
| Cold build, release (s) | 51.6 | same as dev | composer install: 2.1 |
| Rebuild after a one-line edit, release (s) | 3.6 | same as dev | none |
| Server binary (MB) | 48.2 | 51.1 | none |
| 15 tests, already compiled (s) | 0.9 | 0.7 | 0.5 |

The frontend is the same in all three apps. Its production build (npm run build) took 0.5s in the PHP app.

Docker images: chirper-go:bench 235MB, chirper-php:bench 932MB, chirper-php-octane:bench 954MB, chirper-rust:bench 223MB.
