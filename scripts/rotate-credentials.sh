#!/bin/bash
# Credential rotation script
# Helps with rotating AWS keys, API tokens, and other sensitive credentials
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
SECRETS_DIR="$PROJECT_ROOT/secrets"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

usage() {
    echo "Usage: $0 [OPTION] [TYPE]"
    echo
    echo "Credential rotation helper script"
    echo
    echo "Options:"
    echo "  -c, --check     Check credential expiration status"
    echo "  -r, --rotate    Guide through credential rotation"
    echo "  -h, --help      Show this help message"
    echo
    echo "Types (for --rotate):"
    echo "  aws             AWS access keys"
    echo "  github          GitHub personal access tokens"
    echo "  cloudflare      Cloudflare API tokens"
    echo "  all             All credential types"
    echo
    echo "Examples:"
    echo "  $0 --check"
    echo "  $0 --rotate aws"
    echo "  $0 --rotate all"
}

check_aws_credentials() {
    log_step "Checking AWS credentials..."
    
    if [[ ! -f "$SECRETS_DIR/aws/credentials" ]]; then
        log_warn "No AWS credentials file found"
        return 1
    fi
    
    # Check if AWS CLI is available
    if ! command -v aws &> /dev/null; then
        log_warn "AWS CLI not installed. Install it to check credential validity."
        return 0
    fi
    
    # Set the credentials file for AWS CLI
    export AWS_SHARED_CREDENTIALS_FILE="$SECRETS_DIR/aws/credentials"
    
    # Test AWS credentials by getting caller identity
    local profiles
    profiles=$(grep '^\[' "$SECRETS_DIR/aws/credentials" | sed 's/[][]//g' || echo "default")
    
    for profile in $profiles; do
        log_info "Testing AWS profile: $profile"
        if AWS_PROFILE="$profile" aws sts get-caller-identity >/dev/null 2>&1; then
            log_info "✓ Profile '$profile' is valid"
        else
            log_warn "✗ Profile '$profile' may be invalid or expired"
        fi
    done
}

check_github_token() {
    log_step "Checking GitHub token..."
    
    if [[ -z "${TF_VAR_github_token:-}" ]] || [[ "$TF_VAR_github_token" == "PLACEHOLDER_GITHUB_TOKEN" ]]; then
        log_warn "GitHub token not set or is placeholder value"
        return 1
    fi
    
    # Check if curl is available
    if ! command -v curl &> /dev/null; then
        log_warn "curl not available for GitHub token validation"
        return 0
    fi
    
    # Test GitHub token
    local response
    response=$(curl -s -H "Authorization: token $TF_VAR_github_token" \
                    -H "Accept: application/vnd.github.v3+json" \
                    https://api.github.com/user)
    
    if echo "$response" | grep -q '"login"'; then
        local username
        username=$(echo "$response" | grep '"login"' | sed 's/.*"login": "\([^"]*\)".*/\1/')
        log_info "✓ GitHub token is valid for user: $username"
    else
        log_warn "✗ GitHub token may be invalid or expired"
    fi
}

check_cloudflare_token() {
    log_step "Checking Cloudflare API token..."
    
    if [[ -z "${TF_VAR_cloudflare_api_token:-}" ]] || [[ "$TF_VAR_cloudflare_api_token" == "PLACEHOLDER_CLOUDFLARE_TOKEN" ]]; then
        log_warn "Cloudflare API token not set or is placeholder value"
        return 1
    fi
    
    # Check if curl is available
    if ! command -v curl &> /dev/null; then
        log_warn "curl not available for Cloudflare token validation"
        return 0
    fi
    
    # Test Cloudflare token
    local response
    response=$(curl -s -H "Authorization: Bearer $TF_VAR_cloudflare_api_token" \
                    -H "Content-Type: application/json" \
                    https://api.cloudflare.com/client/v4/user/tokens/verify)
    
    if echo "$response" | grep -q '"success": *true'; then
        log_info "✓ Cloudflare API token is valid"
    else
        log_warn "✗ Cloudflare API token may be invalid or expired"
    fi
}

rotate_aws_credentials() {
    log_step "AWS Credential Rotation Guide"
    echo
    echo "To rotate AWS credentials:"
    echo "1. Log into AWS Console"
    echo "2. Go to IAM → Users → [Your User] → Security Credentials"
    echo "3. Create new access key"
    echo "4. Update your credentials in: $SECRETS_DIR/aws/credentials"
    echo "5. Test the new credentials: ./scripts/load-credentials.sh"
    echo "6. Delete the old access key from AWS Console"
    echo
    log_warn "IMPORTANT: Test new credentials before deleting old ones!"
    echo
    
    read -p "Press Enter to open AWS Console (Ctrl+C to cancel)..."
    if command -v open &> /dev/null; then
        open "https://console.aws.amazon.com/iam/home#/security_credentials"
    elif command -v xdg-open &> /dev/null; then
        xdg-open "https://console.aws.amazon.com/iam/home#/security_credentials"
    else
        echo "Open this URL manually: https://console.aws.amazon.com/iam/home#/security_credentials"
    fi
}

rotate_github_token() {
    log_step "GitHub Token Rotation Guide"
    echo
    echo "To rotate GitHub personal access token:"
    echo "1. Go to GitHub → Settings → Developer settings → Personal access tokens"
    echo "2. Generate new token with same permissions as current token"
    echo "3. Update token in your .env file: TF_VAR_github_token=new_token"
    echo "4. Test the new token: ./scripts/load-credentials.sh"
    echo "5. Delete the old token from GitHub"
    echo
    log_warn "IMPORTANT: Note down required permissions before creating new token!"
    echo
    
    read -p "Press Enter to open GitHub settings (Ctrl+C to cancel)..."
    if command -v open &> /dev/null; then
        open "https://github.com/settings/tokens"
    elif command -v xdg-open &> /dev/null; then
        xdg-open "https://github.com/settings/tokens"
    else
        echo "Open this URL manually: https://github.com/settings/tokens"
    fi
}

rotate_cloudflare_token() {
    log_step "Cloudflare API Token Rotation Guide"
    echo
    echo "To rotate Cloudflare API token:"
    echo "1. Go to Cloudflare → My Profile → API Tokens"
    echo "2. Create new token with same permissions as current token"
    echo "3. Update token in your .env file: TF_VAR_cloudflare_api_token=new_token"
    echo "4. Test the new token: ./scripts/load-credentials.sh"
    echo "5. Delete the old token from Cloudflare"
    echo
    
    read -p "Press Enter to open Cloudflare API tokens (Ctrl+C to cancel)..."
    if command -v open &> /dev/null; then
        open "https://dash.cloudflare.com/profile/api-tokens"
    elif command -v xdg-open &> /dev/null; then
        xdg-open "https://dash.cloudflare.com/profile/api-tokens"
    else
        echo "Open this URL manually: https://dash.cloudflare.com/profile/api-tokens"
    fi
}

main() {
    case "${1:-}" in
        -c|--check)
            log_info "Checking credential validity..."
            echo
            
            # Load environment variables if available
            if [[ -f "$PROJECT_ROOT/.env" ]]; then
                set -a
                source "$PROJECT_ROOT/.env"
                set +a
            fi
            
            check_aws_credentials
            check_github_token
            check_cloudflare_token
            ;;
            
        -r|--rotate)
            case "${2:-all}" in
                aws)
                    rotate_aws_credentials
                    ;;
                github)
                    rotate_github_token
                    ;;
                cloudflare)
                    rotate_cloudflare_token
                    ;;
                all)
                    rotate_aws_credentials
                    rotate_github_token
                    rotate_cloudflare_token
                    ;;
                *)
                    log_error "Unknown credential type: ${2}"
                    usage
                    exit 1
                    ;;
            esac
            ;;
            
        -h|--help)
            usage
            ;;
            
        *)
            log_error "Invalid option: ${1:-}"
            usage
            exit 1
            ;;
    esac
    
    echo
    log_info "Credential rotation helper completed"
    log_info "Remember to run './scripts/validate-credentials.sh' after making changes"
}

main "$@"