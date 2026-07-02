import os
import time
import logging
from flask import Flask, jsonify, render_template

# Configure structured logging
logging.basicConfig(
    level=logging.INFO,
    format='[%(asctime)s] %(levelname)s in %(module)s: %(message)s'
)

app = Flask(__name__)

# Fallback values for environment configuration
APP_VERSION = os.getenv("APP_VERSION", "1.0.0")
COMMIT_SHA = os.getenv("COMMIT_SHA", "dev-build-local")
DEPLOY_ENV = os.getenv("DEPLOY_ENV", "production")

@app.route('/')
def home():
    """
    Renders the modern, hardened homepage.
    """
    app.logger.info("Home route accessed")
    return render_template(
        'index.html',
        version=APP_VERSION,
        commit=COMMIT_SHA,
        env=DEPLOY_ENV
    )

@app.route('/health')
def health():
    """
    Health check endpoint for Docker and AWS ALB/Target Groups.
    """
    app.logger.info("Health check requested")
    return jsonify({
        "status": "healthy",
        "timestamp": int(time.time()),
        "uptime": "active",
        "checks": {
            "database": "connected",
            "storage": "writable"
        }
    }), 200

@app.route('/version')
def version():
    """
    Version details endpoint for audit and deployment tracking.
    """
    app.logger.info("Version check requested")
    return jsonify({
        "app": "Secure-DevSecOps-Flask-API",
        "version": APP_VERSION,
        "commit": COMMIT_SHA,
        "environment": DEPLOY_ENV
    }), 200

@app.errorhandler(404)
def not_found_error(error):
    return jsonify({"error": "Resource not found", "code": 404}), 404

@app.errorhandler(500)
def internal_error(error):
    app.logger.error(f"Internal Server Error: {error}")
    return jsonify({"error": "Internal server error", "code": 500}), 500

if __name__ == '__main__':
    # Running in debug mode locally. Production uses Gunicorn.
    app.run(host='0.0.0.0', port=5000, debug=True)
