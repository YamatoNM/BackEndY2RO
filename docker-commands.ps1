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
#  Docker Desktop must be running. Other projects' containers are left alone.
#
#  NOTE: you don't need this script to work in IntelliJ. Pressing Run there
#  starts postgres + redis automatically (spring-boot-docker-compose).
#  This script is for a clean reset, or to run the backend in Docker too.
# =====================================================================


# ---------- 1. DELETE (errors like "No such container" are fine) ----------

# Compose containers, database volume and the built backend image
docker compose --profile app down -v --rmi local

# Containers made by hand with older versions of this script
docker rm -f backend postgres redis
docker volume rm postgres-data
docker network rm ecommerce-net


# ---------- 2. CREATE postgres + redis ----------
#  On first start postgres runs docker\init-db\*.sql (tables + test data).
#  --wait: returns only when both are healthy.

docker compose up -d --wait

#  Want to use IntelliJ? Stop here and press Run.


# ---------- 3. RUN THE BACKEND IN DOCKER ----------
#  Only one backend can run at a time (port 8080).

if (Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue) {
    Write-Host ""
    Write-Host "Port 8080 is already in use (is the app running in IntelliJ?)." -ForegroundColor Yellow
    Write-Host "PostgreSQL and Redis are ready. Stop the other app, then run section 3 again." -ForegroundColor Yellow
    exit 1
}

# Builds the image (a few minutes the first time) and starts the backend
docker compose --profile app up -d --build

# Wait until it has started
Write-Host "Waiting for the backend..."
do {
    Start-Sleep -Seconds 2
    $log = docker compose --profile app logs backend 2>&1 | Out-String
    $state = docker compose --profile app ps backend --format "{{.State}}" 2>$null
} until ($log -match "Started EcommerceApplication|Application run failed" -or $state -ne "running")


# ---------- 4. CHECK ----------
docker compose --profile app ps
docker compose --profile app logs --tail 3 backend
Write-Host ""
Write-Host "Open: http://localhost:8080/swagger-ui.html"


# ---------- Useful later ----------
#  Stop everything:            docker compose --profile app stop
#  Start again (data kept):    docker compose --profile app start
#  Backend logs:               docker compose --profile app logs -f backend
#  Rebuild after code change:  docker compose --profile app up -d --build
#  Stop only the Docker backend (to use IntelliJ):  docker compose --profile app stop backend
