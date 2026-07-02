# ==========================================
# STAGE 1: Builder (Compile dependencies)
# ==========================================
FROM python:3.11-alpine AS builder

WORKDIR /build

# Install build essentials for python packages if needed (none for Flask, but good practice)
RUN apk add --no-cache --virtual .build-deps gcc musl-dev libffi-dev

# Copy only requirements to leverage build caching
COPY app/requirements.txt .

# Create virtual environment and install dependencies
RUN python -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir -r requirements.txt

# Remove build-deps to keep cache clean
RUN apk del .build-deps

# ==========================================
# STAGE 2: Runner (Runtime environment)
# ==========================================
FROM python:3.11-alpine AS runner

# Set secure environment variables
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:$PATH" \
    PORT=5000 \
    APP_VERSION="1.0.0"

WORKDIR /app

# Create a non-root system user and group
RUN addgroup -g 10001 appgroup && \
    adduser -u 10001 -G appgroup -h /home/appuser -D appuser

# Copy virtual environment from builder stage
COPY --from=builder /opt/venv /opt/venv

# Copy application files and templates
COPY --chown=appuser:appgroup app/ /app/

# Restrict permissions: Ensure files are owned by root, but readable by appuser
RUN chown -R root:root /app && \
    chown -R appuser:appgroup /app/templates && \
    chmod -R 555 /app

# Switch to non-root user
USER appuser:appgroup

# Expose port
EXPOSE 5000

# Docker healthcheck using internal wget (standard on alpine)
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:5000/health || exit 1

# Start the Flask app using Gunicorn WSGI server
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "--threads", "4", "app:app"]
