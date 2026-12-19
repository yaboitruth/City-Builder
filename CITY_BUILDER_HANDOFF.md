# StreamPulse City Builder — Project Handoff & Completion Plan

**Repository:** `yaboitruth/forastream`  
**Working branch:** `feature/city-builder`  
**Development environment:** VPS2 (isolated development/testing)  
**Intended production destination:** VPS1, integrated into the existing StreamPulse platform only after completion, testing, and explicit approval.

## 1. Mission and product vision

City Builder gives every StreamPulse user a personal, persistent, customizable city. Users place buildings and landscaping, earn personal XP, unlock functional building blueprints, and eventually connect city buildings to real StreamPulse platform systems.

The city is a personal progression and engagement experience, not a shared city unless a future product decision explicitly introduces that feature.

The immediate goal is to finish and harden the city editor, placement rules, persistence, progression, rendering, and tests. Functional integrations with the wider StreamPulse platform should follow only when their requirements and APIs are understood.

## 2. Non-negotiable operating rules

1. **Keep development isolated on VPS2.** VPS2 is temporary development/testing infrastructure. Do not deploy City Builder to VPS1 or alter production services there without explicit authorization.
2. **No production migration by assumption.** The intended eventual destination is VPS1 alongside the main StreamPulse platform. Integration requires a deliberate migration plan, backups, compatibility review, test plan, and approval.
3. **Work incrementally.** Inspect relevant code and runtime state before editing. Make timestamped backups before risky changes. Prefer small, targeted patches.
4. **One operational step at a time.** For SSH/server work, provide one command, wait for its output, interpret it, then choose the next step. Avoid long opaque command chains.
5. **Validate every change.** Run focused tests, syntax checks, and relevant manual checks after each meaningful patch. Explain risk and rollback.
6. **Protect Git history.** Use branches and ordinary commits. Do not force-push, reset shared history, or rewrite commits as a shortcut. Review working-tree changes before staging.
7. **Protect secrets.** Never put passwords, private keys, API tokens, database credentials, or public server IPs in this document or source control. The VPS2 GitHub deploy key's private half must remain on VPS2.
8. **Do not trust the browser.** Enforce authorization, XP, unlocks, boundaries, ownership, object limits, occupancy, and valid operations on the server.
9. **Preserve established decisions.** If a change appears to conflict with this handoff, inspect the current implementation and discuss the trade-off before changing the design.

## 3. Repository and current checkpoint

The City Builder work is maintained in the main repository:

- Repository: `yaboitruth/forastream`
- Branch: `feature/city-builder`
- Latest implementation checkpoint: `49f0742`
- Commit message: `feat(city-builder): enforce one occupant per tile across all layers`
- Previous checkpoints: `9cf70f1` (editor and landscaping controls), `b3cba87` (schema)
- The branch was pushed to GitHub as a normal fast-forward update. No force push was used.
- The editor/API test suite most recently reported **19/19 passing** (2026-12-18).
- JavaScript syntax checks and `git diff --check` passed at that checkpoint.
- Manual desktop check of the occupancy rules passed (2026-12-18).

The working VPS2 checkout previously contained an unrelated, zero-byte untracked file named `=`. It was intentionally excluded from commits. Do not stage or delete it without inspecting and confirming its purpose.

### Key implementation files

- `public/city-builder.html` — City Builder page and editor structure.
- `public/css/city-builder.css` — editor, canvas, tools drawer, responsive styles.
- `public/js/city-builder.js` — client state, rendering, pointer interactions, placement and batch requests.
- `server/src/routes/cityBuilder.js` — authenticated City Builder API and server-side rules.
- `server/src/utils/cityOccupancy.js` — single source of truth for footprint math and tile occupancy checks.
- `server/src/index.js` — route registration under `/api/city-builder`.
- `server/tests/cityBuilder.test.js` — API and validation tests.
- The preceding schema commit contains the production-oriented City Builder database schema. Inspect the migration/schema files in that commit rather than assuming table definitions from this summary.
- `migrations/20261217_create_city_builder.sql` — base schema.
- `migrations/20261218_city_objects_one_per_cell.sql` — replaces the per-layer unique key on `cb_city_objects` with `UNIQUE (city_id, grid_x, grid_y)`. Contains a pre-check query and rollback. **Applied to the VPS2 integration database only.** Migrations are plain SQL files; there is no migration runner, and `migrations/` is not mounted in the preview container.

Before making changes, inspect the current branch, commit, status, and the exact files involved. This handoff is a checkpoint, not a substitute for reading the code.

## 4. Development environment and preview

The isolated preview environment has been run as:

- Docker container: `city-builder-preview`
- Container port: `43128`
- Host binding: `127.0.0.1` only
- Static root: `/workspace/public`
- Repository mounted read-only in the preview container
- Environment flag: `CITY_BUILDER_ENABLED=true`
- Integration database: `city_builder_integration`
- Node dependencies supplied from `/testdeps/node_modules` using `NODE_PATH=/testdeps/node_modules`

Typical access from a developer workstation uses an SSH tunnel. Substitute the authorized VPS2 host from secure infrastructure records; do not place that host address or credentials in source control:

```powershell
ssh -N -L 127.0.0.1:54328:127.0.0.1:43128 <VPS2_PUBLIC_IP>
```

Then browse to:

```text
http://127.0.0.1:54328/city-builder.html
```

Tunnel troubleshooting (Windows workstation):

- Add `-o ServerAliveInterval=30 -o ExitOnForwardFailure=yes` so the tunnel does not drop silently and fails loudly if the port cannot be bound.
- Antigravity IDE's remote-SSH session auto-forwards ports and may hold nearby local ports such as `54329`. Those do not lead to the preview; a browser pointed at them hangs. Use the port your own tunnel binds.
- On Windows, `bind ... Permission denied` usually means another process holds the port. Find it with `netstat -ano | findstr :<port>` and `tasklist /FI "PID eq <pid>"`. Do not kill the IDE process.
- Test the tunnel independently of the browser with `curl.exe -v http://127.0.0.1:54328/healthz`.
- The preview page auto-authenticates as the persistent `yaboitruth` integration user (0 XP), through `/api/preview/session` injected by the preview server. Requests to `/api/version` and `/api/users/themes` fail in the preview because those routes belong to the main platform; this is harmless.
- Pushing from VPS2 requires the deploy key explicitly: `GIT_SSH_COMMAND='ssh -i ~/.ssh/github_city_builder -o IdentitiesOnly=yes' git push origin feature/city-builder`.
- The preview server's JSON body limit is 64 KB; a 400-operation stroke is roughly 40 KB.

Useful preview operations, after confirming the container still exists and the paths are current:

```bash
docker restart city-builder-preview
docker logs --tail 40 city-builder-preview
docker exec city-builder-preview sh -lc 'cd /workspace/server && node --test tests/cityBuilder.test.js'
```

The preview container's healthcheck has previously been observed probing port `43127` rather than the application port `43128`. A failing health status may therefore be a healthcheck configuration issue rather than proof that the preview app is down. Verify the actual listener and logs before changing infrastructure.

The local VPS2 test runner may not have Express installed in its own dependency tree. The preview container has the test dependencies. Use the working container-based test command unless the environment has since been intentionally changed.

## 5. Product and world architecture decisions

### 5.1 Personal city and grid

- Each user has their own personal city.
- Initial city dimensions: **60 × 60 tiles**.
- Store only user-placed objects (sparse storage); do not persist a row for every empty tile.
- Render only the visible/relevant portion efficiently.
- Design dimensions and validation so expansion to **80 × 80 or larger** can be introduced without rebuilding the data model.
- Enforce grid bounds on the server. Client-side bounds are only a usability aid.

### 5.2 Progression and blueprints

- Personal XP is the primary progression mechanism for unlocking functional building blueprints and placement opportunities.
- The server must derive XP and unlock eligibility from trusted platform data.
- Never accept client-supplied XP, level, unlock status, price, or permission as authoritative.
- Validate blueprint existence, unlock requirements, costs (if any), footprint, and placement permissions on every relevant server operation.
- Keep progression logic centralized and testable so future building categories do not create inconsistent rules.

### 5.3 Object layers

Landscaping is separated into these conceptual layers:

- `path`: roads, sidewalks, and paths.
- `terrain`: terrain/grass.
- `decoration`: trees, shrubs, and flowers.
- Buildings are a separate occupancy-owning layer.

The layer separation is intentional. It supports different tools, rendering, erasing behavior, and validation. Do not collapse these into a single generic tile value without a deliberate migration and design review.

### 5.4 Tile ownership and overlap rules

- Every placed object occupies its defined tile or footprint.
- **Decision (2026-12-18): no layers overlap.** Each tile holds at most one occupant: one building footprint tile, *or* one terrain, *or* one path, *or* one decoration object.
- A building owns **every tile in its full footprint**, not just its anchor/origin tile.
- Only one occupant may own a tile.
- Roads, sidewalks, paths, terrain, trees, shrubs, flowers, and other landscaping must not overlap a building footprint.
- Landscaping layers must not overlap one another unless a future explicit product rule defines a safe, intentional exception.
- Erasing landscaping must never erase, move, or mutate a building.
- Validate the complete footprint and all affected tiles, not only the first tile or object origin.
- Apply the same rules to placement, deletion, movement, rotation, replacement, and batch operations.
- A batch must be validated as a whole against both persisted state and the other operations in that batch. Operation order must not create a way to bypass occupancy.
- Concurrent requests must not be able to claim the same tile. Use appropriate database transactions, locking, uniqueness constraints, or equivalent serialization for the actual schema and database.

**Status (2026-12-18): implemented in `49f0742`.**

- One shared validator in `server/src/utils/cityOccupancy.js`.
- Placing, moving or rotating a building is rejected if any footprint tile holds landscaping.
- No landscaping layer (terrain included) may be placed on a building tile.
- A batch may contain at most one operation per cell, regardless of layer.
- Painting a different layer onto a landscaped tile **replaces** the existing object atomically (product decision).
- Batches are limited to **400 operations** and 64 KB of total metadata. The client sends each stroke as one atomic request, capped at 400 tiles, and skips building tiles while painting.
- Serialization uses the existing per-city `SELECT ... FROM cb_cities ... FOR UPDATE` lock taken by every writer. Landscaping-vs-landscaping is also enforced by the per-cell unique key. Building-vs-landscaping is enforced in code under the city lock. **Decision: no per-tile occupancy table**, to avoid extra database size and VPS load.
- Stable error codes: `OUT_OF_BOUNDS`, `CELL_OCCUPIED_BUILDING`, `CELL_OCCUPIED_OBJECT`, `BATCH_CONFLICT`, `BATCH_TOO_LARGE`, `BLUEPRINT_LOCKED`, `LIMIT_REACHED`.

The original task description follows for reference.

**This cross-layer occupancy enforcement is the highest-priority known completion task.** The existing API has building ownership, footprint, boundary, limits, and transaction/serialization work, but cross-layer safeguards have been identified as incomplete. Inspect the current route, schema, and tests to determine the exact gaps before patching.

## 6. Editor interactions and UX decisions

### 6.1 Tools drawer

- The tools drawer is an overlay inside the city window/panel, not a permanent separate sidebar.
- Keep the city canvas as the primary workspace.
- The mobile Eraser action is accessible without requiring the user to reopen the drawer.

### 6.2 Desktop controls

- Left click: place selected building/object.
- Left drag: paint continuous landscaping strokes.
- Right click/right drag: erase the actual landscaping object under the pointer.
- Middle drag: pan the city.
- Mouse wheel: zoom.
- Do not introduce a permanent desktop eraser toggle unless the product owner explicitly changes the interaction model.
- Suppress the browser context menu only over the city canvas, not globally across the page.

### 6.3 Mobile controls

- Tap: place selected item.
- One-finger drag: paint landscaping.
- Dedicated Eraser in Tools: activate erase mode and close the drawer.
- Floating Erase control: remain accessible; tapping it deactivates erasing and reopens Tools.
- Two-finger drag: pan.
- Pinch: zoom.
- If a second finger joins an active paint/erase stroke, cancel that stroke and do not submit its pending operations.

### 6.4 Pointer and rendering behavior

- Use Pointer Events and pointer capture where appropriate.
- Keep gesture handling robust across mouse, touch, and stylus input.
- Interpolate cells along drag strokes so fast pointer movement does not leave gaps.
- Road/path orientation should follow the direction of travel and bends. Existing decision: rotations 0/180 correspond to the grid X axis; 90/270 correspond to the grid Y axis.
- Zoom maximum: 400%.
- Support drag-to-pan without accidental painting.
- Preserve the established portrait/landscape and responsive behavior of the surrounding StreamPulse platform.
- Avoid unnecessary full-grid DOM or canvas redraws. Sparse state and visible-region rendering are key to scale.

### 6.5 Eraser priority

When an erase action targets a tile containing multiple legacy or malformed layer records, the intended priority is:

1. decoration
2. path
3. terrain

Buildings are protected and are never removed by the landscaping eraser. The backend must enforce this; client priority alone is not security or data integrity.

## 7. Completion roadmap

Complete the work in the following order. Reorder only when code inspection shows a dependency or a security issue requires earlier attention.

### Phase 1 — Audit current implementation

1. Read the current route, schema/migrations, client code, and tests.
2. Trace each API operation from browser request through authentication, validation, database transaction, and response.
3. Identify the authoritative user ID source and ensure every query is scoped to the authenticated user.
4. Document current table names, indexes, foreign keys, object identifiers, and transaction boundaries.
5. Reproduce known gaps with focused tests before changing implementation.
6. Record the baseline test results and current Git status.

Deliverable: a short gap list tied to exact files/functions and reproducible tests.

### Phase 2 — Finish occupancy and transaction integrity (critical)

1. Define one authoritative occupancy validator/service for buildings and all landscaping layers.
2. For buildings, calculate every occupied tile from blueprint footprint, origin, and rotation.
3. Validate all target cells against city bounds.
4. Reject placement when any target tile is occupied by a building or incompatible landscaping object.
5. Reject landscaping placement anywhere inside any building footprint.
6. Apply identical validation to all relevant layers and operations.
7. Validate batch requests against a simulated resulting state so duplicate cells and conflicts within the same batch are rejected deterministically.
8. Ensure deletes and replacements cannot be used to bypass validation.
9. Ensure movement and rotation validate the entire new footprint and do not partially mutate the object.
10. Use transactions and appropriate locking/constraints so concurrent placements cannot overlap.
11. Scope every read/write/delete to the authenticated user's city.
12. Return stable, useful error codes/messages for invalid bounds, occupied cells, locked blueprints, limits, and authorization failures.

Required tests include:
- Building footprint blocks every landscaping layer on every covered tile.
- A building cannot be placed over any landscaping layer.
- Two buildings cannot overlap on any footprint tile.
- Objects cannot cross city boundaries.
- Rotation and movement validate the resulting full footprint.
- Conflicts between operations in one batch are rejected.
- A failed batch leaves no partial writes.
- Concurrent conflicting placements result in at most one success.
- One user cannot read, mutate, or erase another user's objects.
- Erasing a landscaping tile never affects a building.
- Legacy inconsistent rows, if any exist, are handled safely and do not permit new invalid placement.

Do not assume a particular locking strategy without examining the actual database engine, schema, and current transaction implementation.

### Phase 3 — Finish landscaping behavior

1. Verify all three layers have consistent create/read/delete semantics.
2. Verify batch requests have strict operation-count and payload-size limits.
3. Verify drag interpolation is deterministic and does not create duplicate objects in the same cell.
4. Verify path orientation across straight segments, corners, reversals, and disconnected strokes.
5. Verify eraser priority and that eraser operations target actual persisted objects.
6. Ensure the UI reconciles server responses and does not display unsaved state as committed.
7. Handle network errors, rejected operations, retries, and stale state without duplicating objects.
8. Ensure client and server agree on tile coordinates, rotations, object IDs, and layer names.

### Phase 4 — Finish building placement and management

1. Audit blueprint catalog shape and server validation.
2. Verify each blueprint's footprint and rotation behavior.
3. Verify placement previews match server calculations.
4. Verify locked blueprints cannot be placed by manipulating client state or API requests.
5. Verify object limits and per-user quotas are server-enforced.
6. Verify building deletion/movement rules and any future upgrade behavior.
7. Keep building management separate from landscaping erase behavior.
8. Add clear feedback for locked, invalid, occupied, out-of-bounds, and limit-reached states.

### Phase 5 — Persistence and data lifecycle

1. Confirm a user's city is created safely and idempotently.
2. Confirm returning users load the same city and progression.
3. Confirm empty tiles are not individually persisted.
4. Confirm object updates and deletes persist across refresh and re-login.
5. Confirm all records have appropriate ownership and referential integrity.
6. Define safe behavior for deleted users, removed blueprints, and future schema versions.
7. Add migration/rollback notes for every schema change.
8. Consider a repair/reporting tool for detecting historical overlap or malformed objects; do not silently destroy user data.

### Phase 6 — Rendering, performance, and accessibility

1. Measure rendering with a realistically populated city, not only an empty map.
2. Render visible objects efficiently and avoid rebuilding the entire city for every pointer movement.
3. Keep pointer interactions responsive on low-end mobile hardware.
4. Test zoom limits, pan boundaries, pinch gestures, and canvas resize/orientation changes.
5. Prevent accidental browser scrolling/zooming only where necessary for the editor gesture surface.
6. Ensure tool controls have accessible names, visible focus states, and adequate touch targets.
7. Ensure status/error messages are perceivable and not color-only.
8. Check keyboard access where practical and avoid trapping focus in the tools drawer.

### Phase 7 — XP and progression integration

1. Identify the authoritative StreamPulse personal XP source and its current API/service.
2. Read XP from trusted server-side state only.
3. Make unlock checks deterministic and testable.
4. Ensure XP changes cannot be forged through City Builder requests.
5. Define how newly earned XP updates blueprint availability in the UI.
6. Handle stale XP and simultaneous progression updates safely.
7. Test users below, at, and above every unlock threshold.
8. Keep progression separate from display-only client state.

### Phase 8 — Functional building integration

Functional buildings are a later integration phase. Do not invent behavior or wire placeholder buttons to production systems.

For each proposed functional building:
1. Define its purpose and user-visible behavior.
2. Identify the existing StreamPulse subsystem it integrates with.
3. Identify the authenticated API/service and data ownership model.
4. Define permissions, cooldowns, costs, limits, and abuse prevention.
5. Define how city placement affects the feature, if at all.
6. Add server-side integration tests and failure handling.
7. Ensure a missing or disabled subsystem does not break the city editor.
8. Use feature flags where appropriate and keep integrations independently disableable.

Examples may include community, creator, family, or platform activity features, but each must be specified and approved before implementation.

### Phase 9 — Security and abuse resistance

Review every endpoint for:
- Authentication and per-user authorization.
- Input schema validation and strict types.
- Grid coordinate and rotation bounds.
- Blueprint and object existence.
- XP and unlock validation from trusted data.
- Per-user object limits and batch operation limits.
- Payload-size limits and rate limiting appropriate to the platform.
- SQL parameterization and safe transaction handling.
- IDOR protection and cross-user access tests.
- Replay/retry behavior and idempotency where needed.
- Safe error messages that do not expose secrets or internal database details.

Treat every client request as untrusted, even when the normal UI cannot produce that request.

### Phase 10 — Automated and manual acceptance testing

Run focused tests after each patch and the complete relevant suite before declaring completion.

At minimum:
- API authentication and authorization.
- Personal city creation/load.
- Building placement, footprint, rotation, movement, and deletion.
- XP unlock enforcement.
- Landscaping placement, stroke batching, orientation, and erasing.
- Cross-layer and within-batch occupancy.
- Concurrent conflicting writes.
- Persistence after refresh/re-login.
- Object and request limits.
- Mobile and desktop gesture behavior.
- Failure/retry behavior and server/client reconciliation.
- Feature-flag behavior.
- Regression tests for adjacent StreamPulse routes and page behavior.

Manual acceptance:
1. Test an empty city.
2. Place several buildings of different footprints.
3. Attempt landscaping on every tile of each footprint and verify rejection.
4. Paint long and bent roads with fast pointer movement.
5. Erase decorations, paths, and terrain.
6. Verify buildings remain untouched.
7. Test zoom to 400%, pan, and canvas resizing.
8. Repeat core workflows on a real mobile browser.
9. Refresh and re-login to confirm persistence.
10. Test with multiple accounts to confirm strict city isolation.

Record actual test commands, environment, results, and any known limitations in the repository.

## 8. Feature flags and safe failure

- Preserve the server-side `CITY_BUILDER_ENABLED` gate.
- When disabled, City Builder endpoints should not become accessible merely because a client page is loaded or a request is crafted.
- Confirm both page access and API behavior match the intended feature-flag policy.
- Keep the feature disabled in production until the complete deployment plan and approval exist.
- Avoid changing global StreamPulse middleware or unrelated routes to solve a City Builder-only issue.

## 9. Production integration plan — VPS1 (not authorized yet)

VPS1 is the eventual intended integration target, not the current development host. No agent should deploy, migrate, or activate City Builder on VPS1 based solely on this document.

When the project is complete and explicit approval is obtained:

1. Inventory VPS1's current application version, runtime, process manager, database, migrations, reverse proxy, feature flags, and backup procedures.
2. Compare the City Builder branch against the exact production baseline.
3. Resolve integration conflicts in a dedicated integration branch or reviewed pull request.
4. Review schema compatibility, migration ordering, indexes, constraints, and rollback strategy.
5. Take and verify timestamped backups of affected files and database state.
6. Test migrations and application behavior in a production-like staging environment.
7. Prepare a deployment plan with exact commands, expected output, health checks, and rollback steps.
8. Deploy code with City Builder disabled.
9. Apply schema changes only after backup verification and migration approval.
10. Run smoke tests for existing StreamPulse functionality and City Builder API security.
11. Enable the feature only after explicit approval and controlled validation.
12. Monitor logs, errors, database performance, and user reports.
13. Keep a tested rollback path that does not destroy user city data.

Do not assume VPS2 database contents, filesystem paths, dependencies, or process configuration can be copied directly to VPS1. Reconcile against the actual production environment.

## 10. Git and release discipline

- Continue work on `feature/city-builder` or create focused sub-branches for substantial changes.
- Use descriptive commits and keep changes scoped.
- Inspect `git status` before staging. Do not accidentally include the untracked `=` file.
- Never commit secrets, environment files, private keys, database dumps, or production data.
- Push normally; do not force-push.
- Review diffs and tests before opening or merging a pull request.
- Keep this handoff document updated when architecture, commands, status, or acceptance criteria change.
- A GitHub deploy key grants repository write access. Keep its private key on the authorized VPS2 host and rotate/revoke it if that host is retired or compromised.

## 11. Definition of done

City Builder is ready for production-integration review only when all of the following are true:

- Every user has a persistent, isolated personal city.
- The 60 × 60 sparse grid works and the model supports future expansion.
- Buildings own their full footprints.
- No invalid overlap can be created through any API operation, batch, movement, rotation, or concurrent request.
- Server-side XP, unlock, ownership, bounds, and quota rules are authoritative.
- Landscaping tools and gestures work consistently on desktop and mobile.
- Erasing landscaping cannot affect buildings.
- Rendering and interaction remain performant at realistic city sizes.
- Data persists reliably and failures do not create partial or duplicated state.
- Security, regression, and acceptance tests pass.
- Documentation, migrations, operational steps, and rollback plans are current.
- Functional building integrations are implemented only to approved specifications.
- Production integration has a reviewed plan and explicit authorization.

A passing test suite alone is not sufficient if the critical occupancy, authorization, or concurrency cases are untested.

## 12. Immediate next actions for the successor

**Current status (2026-12-18):** Phases 1 and 2 are complete; the occupancy fix (`49f0742`) passed automated tests (19/19) and a manual desktop check. Phase 3 (landscaping behavior: stroke queueing, rejection feedback, retry/reconciliation, road orientation) is in progress. Mobile manual validation of the occupancy changes is still recommended.

Original checklist:

1. Confirm the checked-out branch and latest commit; fetch from GitHub and inspect status without discarding local changes.
2. Read this document and inspect the actual schema, route, client, and tests.
3. Establish a baseline by running the existing City Builder tests in the working preview container.
4. Build a precise occupancy-rule matrix for building/building, building/path, building/terrain, building/decoration, and landscaping-layer conflicts.
5. Add failing tests for every missing case before implementing the cross-layer occupancy fix.
6. Implement the smallest safe server-side change, with transaction/concurrency protection appropriate to the database.
7. Run focused tests, full relevant tests, syntax checks, and desktop/mobile manual validation.
8. Commit and push the verified changes to the feature branch.
9. Continue through the roadmap, updating this handoff as decisions and status change.
10. Stop before any VPS1 deployment or production activation and obtain explicit approval.

## 13. Final instruction to any successor agent

The most important immediate technical priority was **server-enforced, transaction-safe occupancy across the complete building footprint and all landscaping layers**. This was completed on 2026-12-18 (see §5.4). Keep it intact: any new write path must use `server/src/utils/cityOccupancy.js` and take the per-city lock.

Preserve the personal-city model, sparse 60 × 60 grid, XP-based blueprint progression, separate landscaping layers, mobile/desktop interaction decisions, and VPS2 isolation. Inspect before editing, back up before risky changes, work in small validated steps, and communicate each operational action clearly.

**This document authorizes development guidance only. It does not authorize production deployment, VPS1 changes, data migration, or feature activation.**
