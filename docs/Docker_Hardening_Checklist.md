# Docker Hardening Security Checklist

This document details the container hardening configurations implemented in the project `Dockerfile` and `docker-compose.yml` to secure the Flask application and Nginx reverse proxy.

## Container Security Controls

### 1. Minimal Base Image
* **Risk**: Large base images contain shells, package managers, and development utilities that expand the attack surface.
* **Control**: Use Alpine Linux Slim (`python:3.11-alpine` and `nginx:alpine-slim`) which minimizes installed libraries and limits options for attackers post-compromise.

### 2. Multi-Stage Build Isolation
* **Risk**: Build-time tools (compilers, development headers, git) add bloat and potential security vulnerabilities to the final runtime image.
* **Control**: Separated build environment (`builder` stage) from execution environment (`runner` stage). Only compiled Python wheels and application source code are transferred to the final runner image.

### 3. Non-Root Execution (`USER` Directive)
* **Risk**: Running containers as `root` (UID 0) gives processes host-equivalent root system permissions if a container breakout occurs.
* **Control**: 
  - Create a custom user and group (`appuser:appgroup` with UID/GID `10001`).
  - Run the Flask container under `USER appuser:appgroup`.
  - Nginx runs under standard unprivileged `nginx` user.

### 4. Read-Only Root Filesystem
* **Risk**: Writable filesystems allow malicious actors to modify application files, drop web shells, or write scripts.
* **Control**:
  - Enforce `read_only: true` on both the Flask and Nginx services in `docker-compose.yml`.
  - Application files (`/app`) are read-only (`chmod 555`).
  - Read-only constraints require mounting temporary writable directories (`tmpfs`) for system processes:
    - Flask `tmpfs` mounts: `/tmp` (mode 1777) and `/home/appuser`.
    - Nginx `tmpfs` mounts: `/tmp`, `/var/cache/nginx`, and `/var/run`.

### 5. Linux Capability Restrictions
* **Risk**: Default container runtimes grant a subset of system privileges (Linux capabilities) that can be abused for kernel exploits.
* **Control**:
  - Dropped all capabilities by default (`cap_drop: [ALL]`).
  - For Nginx, only standard port binding is enabled (`cap_add: [NET_BIND_SERVICE]`), while dropping the rest.
  - Disable privilege escalation: `no-new-privileges:true` is added to prevent setuid/setgid binary escalation.

### 6. Healthchecks
* **Risk**: Silent application failures or deadlocks can go unnoticed, degrading service availability.
* **Control**: Added automated container `HEALTHCHECK` running every 30 seconds using Alpine's unprivileged `wget --spider` to query `/health`.

---

## Quick Reference Hardening Table

| Security Control | Implementation Location | Done / Status |
|------------------|-------------------------|---------------|
| Multi-Stage Build | `Dockerfile` (Lines 4, 18) | [x] Completed |
| Non-Root User | `Dockerfile` (Lines 27, 41) | [x] Completed |
| Drop Capabilities | `docker-compose.yml` (Lines 16, 36) | [x] Completed |
| Read-Only Root FS | `docker-compose.yml` (Lines 12, 29) | [x] Completed |
| Tmpfs for Writable paths | `docker-compose.yml` (Lines 13-15, 30-32) | [x] Completed |
| No New Privileges | `docker-compose.yml` (Lines 10, 27) | [x] Completed |
| Hardened Nginx SSL | `nginx.conf` (Lines 31-36) | [x] Completed |
| Injected HTTP Headers | `nginx.conf` (Lines 38-44) | [x] Completed |
| Version Disclosure Off | `nginx.conf` (Lines 22) | [x] Completed |
