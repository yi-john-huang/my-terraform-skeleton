#!/bin/bash
# Secure credential loading script
# This script safely loads credentials from the secrets directory
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
SECRETS_DIR="$PROJECT_ROOT/secrets"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if secrets directory exists
if [[ ! -d "$SECRETS_DIR" ]]; then
    log_error "Secrets directory not found: $SECRETS_DIR"
    exit 1
fi

# Load AWS credentials if they exist
if [[ -f "$SECRETS_DIR/aws/credentials" ]]; then
    export AWS_SHARED_CREDENTIALS_FILE="$SECRETS_DIR/aws/credentials"
    log_info "Loaded AWS credentials from $SECRETS_DIR/aws/credentials"
else
    log_warn "AWS credentials not found at $SECRETS_DIR/aws/credentials"
    log_info "Copy $SECRETS_DIR/aws/credentials.template to create it"
fi

# Load environment variables from .env if it exists
ENV_FILE="$PROJECT_ROOT/.env"
if [[ -f "$ENV_FILE" ]]; then
    log_info "Loading environment variables from .env"
    # Safely load .env file
    set -a
    source "$ENV_FILE"
    set +a
    
    # Mask sensitive values in logs
    if [[ -n "${TF_VAR_github_token:-}" ]]; then
        log_info "GitHub token loaded (${TF_VAR_github_token:0:8}...)"
    fi
    if [[ -n "${TF_VAR_cloudflare_api_token:-}" ]]; then
        log_info "Cloudflare token loaded (${TF_VAR_cloudflare_api_token:0:8}...)"
    fi
else
    log_warn ".env file not found at $ENV_FILE"
    log_info "Copy .env.template to .env to create it"
fi

# Verify critical environment variables
missing_vars=()

if [[ -z "${AWS_PROFILE:-}" ]] && [[ -z "${AWS_ACCESS_KEY_ID:-}" ]]; then
    missing_vars+=("AWS_PROFILE or AWS_ACCESS_KEY_ID")
fi

if [[ -z "${TF_VAR_github_token:-}" ]] || [[ "$TF_VAR_github_token" == "PLACEHOLDER_GITHUB_TOKEN" ]]; then
    missing_vars+=("TF_VAR_github_token")
fi

if [[ -z "${TF_VAR_cloudflare_api_token:-}" ]] || [[ "$TF_VAR_cloudflare_api_token" == "PLACEHOLDER_CLOUDFLARE_TOKEN" ]]; then
    missing_vars+=("TF_VAR_cloudflare_api_token")
fi

if [[ ${#missing_vars[@]} -gt 0 ]]; then
    log_error "Missing or placeholder values for required variables:"
    for var in "${missing_vars[@]}"; do
        log_error "  - $var"
    done
    log_info "Update your .env file and secrets/ directory"
    exit 1
fi

log_info "All credential checks passed"
log_info "You can now run terraform commands securely"
echo
echo "Example usage:"
echo "  source ./scripts/load-credentials.sh"
echo "  terraform plan"
echo "  terraform apply"