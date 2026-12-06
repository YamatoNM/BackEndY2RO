# =====================================================================
#  Docker: delete everything for this project, then run it again
# =====================================================================
#  Run it from the project folder (where docker-compose.yml is):
#
#     powershell -ExecutionPolicy Bypass -File .\docker-commands.ps1
#
#  Or copy the commands one at a time into a terminal.
#
#  Result:
#     postgres  -> localhost:5433   (user postgres, password 123, db e-commerce)
#     redis     -> localhost:6380
#     backend   -> http://localhost:8080/swagger-ui.html
#     login     -> user@impact.md / user123   or   admin@impact.md / admin123
#
#  Docker Desktop must be running.
#  Your other projects' containers are left alone.
# =====================================================================


# ---------- 1. DELETE (errors like "No such container" are fine) ----------

# Containers started by hand
docker rm -f backend postgres redis

# Containers/volumes left over from "docker compose up"
docker compose down -v

# Database data (the password is set only when this volume is first created)
docker volume rm postgres-data

# Network
docker network rm ecommerce-net

# Old backend images
docker image rm ecommerce-backend


# ---------- 2. CREATE ----------

# Network: containers on it reach each other by name (postgres, redis)
docker network create ecommerce-net

# Volume: keeps the database files when the container is removed
docker volume create postgres-data

# PostgreSQL - on first start it runs docker\init-db\*.sql (tables + test data)
docker run -d --name postgres --network ecommerce-net `
  -e POSTGRES_DB=e-commerce -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=123 `
  -p 5433:5432 `
  -v postgres-data:/var/lib/postgresql/data `
  -v "${PWD}\docker\init-db:/docker-entrypoint-initdb.d:ro" `
  postgres:16-alpine

# Redis
docker run -d --name redis --network ecommerce-net -p 6380:6379 redis:7-alpine

# Wait until PostgreSQL is ready
Write-Host "Waiting for PostgreSQL..."
do { Start-Sleep -Seconds 2; docker exec postgres pg_isready -U postgres -d e-commerce *> $null } until ($LASTEXITCODE -eq 0)
Start-Sleep -Seconds 3


# ---------- 3. RUN THE BACKEND ----------
#  Option A: IntelliJ -> stop here and press Run (it uses ports 5433 / 6380).
#  Option B: Docker   -> the commands below.
#  Only one of them can run at a time (both use port 8080).

# Port 8080 must be free (e.g. stop the app in IntelliJ first)
if (Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue) {
    Write-Host ""
    Write-Host "Port 8080 is already in use (is the app running in IntelliJ?)." -ForegroundColor Yellow
    Write-Host "PostgreSQL and Redis are ready. Stop the other app, then run section 3 again." -ForegroundColor Yellow
    exit 1
}

# Build the image (a few minutes the first time)
docker build -t ecommerce-backend .

# Start it. Inside Docker the internal ports 5432 / 6379 are used.
docker run -d --name backend --network ecommerce-net -p 8080:8080 `
  -e SPRING_PROFILES_ACTIVE=dev `
  -e APP_DB_HOST=postgres -e APP_DB_PORT=5432 -e APP_DB_PASSWORD=123 `
  -e APP_REDIS_HOST=redis -e APP_REDIS_PORT=6379 `
  ecommerce-backend

# Wait until it has started
Write-Host "Waiting for the backend..."
do {
    Start-Sleep -Seconds 2
    $log = docker logs backend 2>&1 | Out-String
    $state = docker inspect -f "{{.State.Status}}" backend 2>$null
} until ($log -match "Started EcommerceApplication|Application run failed" -or $state -ne "running")


# ---------- 4. CHECK ----------
docker ps --filter "name=^/(postgres|redis|backend)$"
docker logs --tail 3 backend
Write-Host ""
Write-Host "Open: http://localhost:8080/swagger-ui.html"


# ---------- Useful later ----------
#  Stop everything:           docker stop backend postgres redis
#  Start again (data kept):   docker start postgres redis backend
#  See backend logs:          docker logs -f backend
#  Rebuild after code change: docker rm -f backend; docker build -t ecommerce-backend .; then the "docker run ... backend" command again
