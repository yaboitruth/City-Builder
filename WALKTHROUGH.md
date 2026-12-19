# Self-Hosted Multi-User Streaming Platform — Deployment & Operational Walkthrough

**Platform URL:** [https://live.forastream.com/](https://live.forastream.com/)  
**Server Location:** `/var/www/stream/` on IONOS VPS (`212.227.241.59`)

---

## 1. System Overview & Deployed Components

| Layer | Component | Status | Port / Routing |
| :--- | :--- | :--- | :--- |
| **Swap Space** | Linux Swapfile | **4.0 GB Active** | `/swapfile` (fstab enabled) |
| **Media Gateway** | SRS v5 (Docker) | **Running** | `1935/tcp` (RTMP), `8000/udp` (WebRTC), `1985/tcp` (API), `8080/tcp` (HLS) |
| **Backend & Chat** | Node.js Express & Socket.io | **Online** (PM2) | `5050/tcp` |
| **Database** | MariaDB | **Active** | `3306/tcp` (`stream_platform` database) |
| **Web Server / Proxy** | Apache Reverse Proxy | **Active** | `80/tcp` & `443/tcp` (proxies UI, API, WebSockets, `/rtc/`, and `/live/`) |

---

## 2. Directory Structure (`/var/www/stream/`)

```
/var/www/stream/
├── docker/
│   ├── docker-compose.yml           # SRS v5 container service (host networking)
│   └── srs.conf                     # SRS media server configuration & webhooks
├── server/
│   ├── package.json                 # Express, Socket.io, mysql2, bcryptjs, jwt
│   ├── .env                         # Port 5050, MariaDB credentials, JWT secret
│   ├── ecosystem.config.js          # PM2 process auto-restart configuration
│   └── src/
│       ├── config/db.js             # MariaDB connection pool
│       ├── middleware/auth.js       # JWT & session verification
│       ├── routes/
│       │   ├── auth.js              # Register, login, profile, stream key reset
│       │   ├── streams.js           # Directory listing & SRS status sync
│       │   └── srs_webhook.js       # on_publish stream-key auth validator
│       ├── sockets/chat.js          # Channel-scoped real-time chat rooms
│       └── index.js                 # HTTP & WebSocket server entry point
├── public/
│   ├── index.html                   # Dark glassmorphic channel directory
│   ├── login.html                   # Auth portal (Sign in / Sign up)
│   ├── studio.html                  # Broadcaster "Go Live" WebRTC Studio
│   ├── watch.html                   # Viewer player (WebRTC low-latency + HLS.js) & live chat
│   ├── css/
│   │   └── app.css                  # Tailored dark-mode glassmorphic theme
│   └── js/
│       ├── srs.sdk.js               # SRS WebRTC publisher & player adapter
│       ├── studio.js                # Broadcaster studio controls & media capture
│       ├── watch.js                 # Dual-mode player loader & channel synchronization
│       └── chat.js                  # Socket.io chat client
├── schema.sql                       # Database initialization schema
└── implementation_plan.md           # Technical blueprint
```

---

## 3. How to Use the Platform

### A. Browsing Live Streams
- Visit [https://live.forastream.com/](https://live.forastream.com/)
- View real-time active broadcasters, live tags, viewer counters, and categories.

### B. Broadcasting from Web Browser (No Software Required)
1. Go to [https://live.forastream.com/login.html](https://live.forastream.com/login.html) and sign in (or register a new channel).
2. The browser redirects to [https://live.forastream.com/studio.html](https://live.forastream.com/studio.html).
3. Allow camera and microphone permissions when prompted.
4. Select desired camera/microphone, or toggle **Share Screen**.
5. Set your stream title and category, then click **Go Live**.
6. The platform initiates a direct WebRTC broadcast to the SRS media server. The status updates to **LIVE** with an active broadcast timer.

### C. Broadcasting via OBS Studio (RTMP Ingest)
1. In the Broadcaster Studio, click **OBS Credentials**.
2. Copy the **Server URL** and your private **Stream Key**:
   - **Service**: Custom
   - **Server**: `rtmp://212.227.241.59/live`
   - **Stream Key**: `sk_live_...`
3. Click **Start Streaming** in OBS.
4. SRS automatically contacts the Node.js webhook (`POST /api/srs/on-publish`). If the stream key matches your account in the database, the stream connects immediately and turns live in the directory.

### D. Watching a Live Stream & Chatting
- Visit [https://live.forastream.com/watch.html?channel=<username>](https://live.forastream.com/watch.html?channel=streamer1)
- The video player connects using ultra-low latency WebRTC (sub-second glass-to-glass delay), with automatic fallback to HLS.
- Chat messages sent in the right-hand panel appear instantly across all viewers and the broadcaster's dock.

---

## 4. Verification Results

- **Health Check**: `curl -s http://127.0.0.1:5050/api/health` -> `{"status":"ok","db":"connected"}`
- **SRS Webhook Validation**:
  - Valid stream key -> `{"code":0,"message":"Stream accepted"}`
  - Invalid stream key -> `{"code":1,"message":"Unauthorized stream key"}` (rejected)
- **Port 80 Reverse Proxy**: Tested and serving Express static files, REST APIs, WebSockets, and SRS WebRTC signaling.

---

## 5. The "Families" System & Tag Architecture

### 5.1 Architecture & Database Tables
- `families`: `id, name, tag (VARCHAR(4) UNIQUE), flag_url, owner_id, description, created_at`
- `family_members`: `family_id, user_id, role ('admin', 'vip', 'mod', 'member'), joined_at`
- `family_invites_requests`: `id, family_id, user_id, status ('pending', 'approved', 'rejected'), requested_at`
- `family_xp_log`: `id, family_id, xp_amount, source_type ('stream_hours', 'chat_engagement', 'mini_game', 'paid_boost'), description, timestamp`
- `channel_moderations`: `id, channel_username, target_username, moderator_username, action_type ('timeout', 'ban'), expires_at, reason`

### 5.2 Global Tag Prepend & Flag Rendering
- Format: `[TAG] Username` (e.g., `[TRTH] Truth`).
- Embedded dynamically in:
  - Homepage cards (`/`): links directly to the squad hub.
  - Watch room top broadcaster pill (`/watch.html?channel=...`).
  - Studio top broadcaster dock (`/studio.html`).
  - Chat message streams (`/watch.html`, `/studio.html`).
  - Universal profile modal (`profile-modal.js`).
- Family flag banner upload pipeline: `/api/families/:id/flag` saves PNG/JPG banners to `/uploads/flags/`.

### 5.3 Automated Cross-Stream Moderation
- When a user performs moderation (delete message, 5m timeout, ban):
  1. Checks if channel owner belongs to `Family X`.
  2. Checks if acting moderator belongs to `Family X` with role `mod` or `admin`.
  3. If true, grants cross-stream moderation authorization bypass across all family members' streams.
  4. Real-time broadcast events: `chat:message_deleted`, `chat:user_timed_out`, `chat:user_banned`.

### 5.4 Competitive Leaderboard & XP Hooks
- Leaderboard Endpoint: `GET /api/leaderboard/families` (and `GET /api/families/leaderboard`).
- XP sources tracked in `family_xp_log`:
  - `chat_engagement`: Rate-limited +5 XP per active chatting member.
  - `stream_hours`: Broadcaster endurance streaming hours.
  - `mini_game`: Milestone bonuses.
  - `paid_boost`: Squad power cheer (+50 XP).
- Family Hub Portal: [https://live.forastream.com/family/TRTH](https://live.forastream.com/family/TRTH) and [https://live.forastream.com/families](https://live.forastream.com/families).

---

## 6. Superadmin Platform Control Panel

**Access URL:** [https://live.forastream.com/admin](https://live.forastream.com/admin) (or `/admin.html`)

### 6.1 Security & Access Restrictions
- **Zero Public Access**: The Control Panel and its underlying `/api/admin/*` API endpoints are strictly guarded by `requireAdmin` middleware.
- **Database-Level Verification**: User privileges are verified on every single request against `users.is_admin = 1`. Any unauthenticated or non-admin request is instantly rejected with `401 Unauthorized` or `403 Forbidden`.
- **Primary Administrator**: The user `yaboitruth` is designated with primary Administrator privileges.
- **Frontend Gating**: If an unauthorized user accesses `/admin`, a full-screen "Access Denied" shield is rendered and no platform data or control tabs are displayed.

### 6.2 Platform Controls & Capabilities
1. **Overview & Telemetry**:
   - Real-time counters: Active live streams, total registered accounts, family squads, circulating coin economy, gifts exchanged, and banned accounts.
   - Live SRS Media Gateway probe: Version, WebRTC signaling on port 1985, HLS on port 8080, and active ingest streams.
   - Host system metrics: Node runtime version, OS uptime, CPU cores, load average, and RAM usage gauge.
   - Instant platform-wide announcement broadcast tool.

2. **Live Streams & Killswitch**:
   - Real-time monitoring of all active broadcasters with viewer count, peak viewers, session ID, and stream start times.
   - 1-click **Kill Stream (Killswitch)** button: Immediately sets `is_live = 0`, kicks client from SRS gateway via HTTP API, and emits `broadcast:ended` to all viewers on Socket.io.

3. **User Management & Powers**:
   - Searchable directory of all platform accounts.
   - **Coin Balance Adjustments**: Add, subtract, or set exact coin balances for any user.
   - **Account Bans / Suspensions**: Ban/unban accounts with custom reason; banned users are blocked from logging in, publishing streams, or chatting.
   - **Administrator Privileges**: Grant or revoke superadmin status directly from the panel.
   - **Stream Key & Password Management**: Regenerate private stream keys or assign new passwords.
   - **Account Deletion**: Permanently remove user accounts and associated records.

4. **Family Squads**:
   - Manage all squads: tag, name, owner, member count, total XP, and fee status.
   - Grant or deduct squad XP bonus points.
   - Toggle monthly fee status between `paid` and `past_due`.
   - Transfer squad ownership or disband/delete squads.

5. **Global Chat & Moderation**:
   - Real-time multi-channel chat monitor.
   - Delete any message globally with real-time removal across all client screens.
   - 1-click channel chat purge tool.
   - Audit and revoke active channel timeouts and bans.

6. **Economy & Gift Catalog**:
   - Configure platform gifts: Name, emoji, coin cost, category tier, and animation effects.
   - Create new custom gifts and delete deprecated gifts.
   - Real-time gift transaction ledger.

7. **Server Console & PM2 Logs**:
   - Live output stream viewer for the Node.js process and media pipeline directly in the browser.
