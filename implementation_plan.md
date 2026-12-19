# Self-Hosted Multi-User Streaming Platform Implementation Plan

**Target Host:** IONOS VPS (`212.227.241.59`)  
**Project Path:** `/var/www/stream/`

---

## 1. Environment & Target Specifications

- **Server Specs:** 4 vCPUs, 3.8 GB RAM (~4 GB), 116 GB NVMe disk, Ubuntu 24.04 LTS.
- **Node.js Environment:** Node.js `v20.20.2`, `npm 10.8.2`, `pm2 7.0.3` installed and ready.
- **Database:** Local MariaDB running on port `3306`. We will provision a dedicated `stream_platform` database.
- **Current State:** Clean environment; 0 MB swap; Docker not yet installed.

---

## 2. Architecture & Port Map

- **Media Gateway (SRS v5 via Docker)**:
  - `1935/tcp`: RTMP Ingestion (OBS Studio)
  - `1985/tcp`: SRS HTTP API & WebRTC Signaling
  - `8080/tcp`: SRS HTTP streaming (HLS fragments `.m3u8` / `.ts`)
  - `8000/udp`: WebRTC Media Streaming (`candidate 212.227.241.59;`)
- **Backend & Chat (Node.js/Express & Socket.io)**:
  - Port `5050` (managed via PM2)
  - Interacts with MariaDB on port `3306`
  - Handles SRS auth webhook (`POST /api/srs/on-publish` to validate stream keys)
- **Web & Reverse Proxy**:
  - Apache / Reverse Proxy forwarding `/stream/` (or port 5050), `/rtc/` (SRS 1985), and `/live/` (SRS 8080).

---

## 3. Implementation Steps

### Step 1: VPS Base Provisioning
1. **Provision 4 GB Swap File**:
   - `fallocate -l 4G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile`
   - Add to `/etc/fstab` for persistence to prevent OOM kernel crashes.
2. **Install Docker Engine**:
   - Install `docker.io` and `docker-compose-v2`.
   - Enable and start docker service.
3. **Configure Firewall**:
   - Ensure `1935/tcp` (RTMP), `5050/tcp` (App), `8000/udp` (WebRTC) are open.

### Step 2: Media Server Deployment (`/var/www/stream/docker/`)
1. Create `/var/www/stream/docker/srs.conf`:
   - Configured with `candidate 212.227.241.59;`
   - WebRTC & RTMP interoperability (`rtmp_to_rtc on; rtc_to_rtmp on;`)
   - Low-latency HLS fragments (2s)
   - HTTP hooks:
     - `on_publish http://127.0.0.1:5050/api/srs/on-publish;`
     - `on_unpublish http://127.0.0.1:5050/api/srs/on-unpublish;`
2. Create `/var/www/stream/docker/docker-compose.yml`:
   - Runs `ossrs/srs:5` using `--net=host` and `restart: unless-stopped`.
   - Start container and verify API at `http://127.0.0.1:1985/api/v1/versions`.

### Step 3: Database & Backend Core (`/var/www/stream/server/`)
1. **Initialize MariaDB Database**:
   - Create database `stream_platform`.
   - Initialize tables: `users` (credentials & stream keys), `streams` (live status & metrics), `chat_messages` (persisted chat logs).
2. **Node.js Express & Socket.io Service**:
   - Dependencies: `express`, `socket.io`, `mysql2`, `bcryptjs`, `jsonwebtoken`, `cors`, `dotenv`.
   - Webhook endpoint (`/api/srs/on-publish`): validates stream key against database; returns `{ "code": 0 }` to allow or `{ "code": 1 }` to reject.
   - Auth endpoints (`/api/auth/register`, `/api/auth/login`, `/api/auth/me`, `/api/auth/reset-key`).
   - Streams directory endpoint (`/api/streams`): queries active channels and stats.
   - Real-time chat socket rooms scoped per channel (`room:<username>`).
3. **PM2 Process**:
   - Register and start `stream-api` via PM2 with memory limit 200MB and auto-restart.

### Step 4: Frontend & Broadcaster Studio (`/var/www/stream/public/`)
1. **Homepage Channel Directory (`index.html`)**:
   - Modern Twitch/Kick dark-mode design with glowing live badges, category filters, and live broadcaster cards.
2. **Broadcaster Studio (`studio.html`)**:
   - In-browser camera and microphone capture (`navigator.mediaDevices.getUserMedia`).
   - Direct WebRTC publishing to SRS via SRS JS SDK.
   - Device selectors (camera/mic/screen share), mute/video toggle.
   - Stream key & RTMP OBS credentials modal (`rtmp://212.227.241.59/live/<stream_key>`).
   - Live stream title/category editor and broadcaster chat dock.
3. **Viewer Watch Page (`watch.html`)**:
   - Adaptive video player (WebRTC ultra-low-latency + HLS.js fallback).
   - Streamer information bar and live viewer counter.
   - Interactive Socket.io real-time chat with color-coded usernames and auto-scroll.

### Step 5: Web Proxy Integration & Verification
1. Proxy `/stream/`, `/rtc/`, and `/live/` or expose clean port `5050`.
2. Perform end-to-end verification:
   - Account registration & stream key generation.
   - Browser WebRTC broadcast test.
   - Stream authorization rejection test (invalid stream key).
   - Viewer watch test & live chat messaging.

---

## 4. Verification Commands

- **Swap & Memory**: `free -m` (confirm 4GB swap active).
- **Docker & SRS**: `docker ps` and `curl -s http://127.0.0.1:1985/api/v1/versions`.
- **Database**: `mysql -uroot -p4ae4ed5ced8ddf6b -e 'SHOW TABLES IN stream_platform;'`.
- **Backend API**: `curl -s http://127.0.0.1:5050/api/health`.
- **Stream Auth Hook**: Test curl POST to `/api/srs/on-publish`.
