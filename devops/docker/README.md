# Docker — DineDesk image + local compose test

## Build (from the DineDesk repo root)

```powershell
docker build -f docker/Dockerfile -t dinedesk:latest .
docker run -p 3000:3000 -e DATABASE_URL="mysql://dinedesk:<password>@host.docker.internal:3306/dinedesk" -e JWT_SECRET="<secret>" dinedesk:latest
```

## Local 3-tier test (Docker Desktop on Windows)

```powershell
docker compose -f docker/docker-compose.yml up --build
# App: http://localhost:3000   phpMyAdmin (tools profile): http://localhost:8081
docker compose -f docker/docker-compose.yml down
```

`DATABASE_URL` must point at a reachable MySQL. In compose the app waits for
the healthy `mysql` service and runs `prisma migrate deploy` before starting.
