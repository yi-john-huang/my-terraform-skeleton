#!/bin/bash
# Credential validation script
# Checks for exposed credentials and validates security settings
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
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

check_file_permissions() {
    local file="$1"
    local expected_perms="$2"
    
    if [[ -f "$file" ]]; then
        local actual_perms=$(stat -f "%A" "$file" 2>/dev/null || stat -c "%a" "$file" 2>/dev/null)
        if [[ "$actual_perms" != "$expected_perms" ]]; then
            log_warn "File $file has permissions $actual_perms, expected $expected_perms"
            return 1
        else
            log_info "✓ File $file has correct permissions ($actual_perms)"
        fi
    fi
    return 0
}

check_directory_permissions() {
    local dir="$1"
    local expected_perms="$2"
    
    if [[ -d "$dir" ]]; then
        local actual_perms=$(stat -f "%A" "$dir" 2>/dev/null || stat -c "%a" "$dir" 2>/dev/null)
        if [[ "$actual_perms" != "$expected_perms" ]]; then
            log_warn "Directory $dir has permissions $actual_perms, expected $expected_perms"
            return 1
        else
            log_info "✓ Directory $dir has correct permissions ($actual_perms)"
        fi
    fi
    return 0
}

check_for_exposed_secrets() {
    log_info "Checking for exposed secrets in tracked files..."
    
    # Check if we're in a git repo
    if ! git rev-parse --git-dir > /dev/null 2>&1; then
        log_warn "Not in a git repository, skipping git checks"
        return 0
    fi
    
    # Patterns to search for (case-insensitive)
    local patterns=(
        "aws_access_key_id.*=.*[A-Z0-9]{20}"
        "aws_secret_access_key.*=.*[A-Za-z0-9+/]{40}"
        "github.*token.*=.*gh[ups]_[A-Za-z0-9]{36}"
        "password.*=.*[^PLACEHOLDER].*[^TEMPLATE]"
        "secret.*=.*[^PLACEHOLDER].*[^TEMPLATE]"
    )
    
    local found_secrets=false
    for pattern in "${patterns[@]}"; do
        if git grep -i -E "$pattern" -- '*.tf' '*.tfvars' '*.env' '*.json' '*.yml' '*.yaml' 2>/dev/null | grep -v template | grep -v example; then
            log_error "Found potential exposed secret matching pattern: $pattern"
            found_secrets=true
        fi
    done
    
    if [[ "$found_secrets" == "false" ]]; then
        log_info "✓ No exposed secrets found in tracked files"
    fi
    
    return 0
}

main() {
    log_info "Starting credential validation..."
    echo
    
    # Check directory permissions
    check_directory_permissions "$PROJECT_ROOT/secrets" "700"
    
    # Check file permissions for sensitive files
    check_file_permissions "$PROJECT_ROOT/secrets/README.md" "600"
    check_file_permissions "$PROJECT_ROOT/secrets/aws/credentials.template" "600"
    
    if [[ -f "$PROJECT_ROOT/.env" ]]; then
        check_file_permissions "$PROJECT_ROOT/.env" "600"
    else
        log_info "No .env file found (this is okay if using other methods)"
    fi
    
    if [[ -f "$PROJECT_ROOT/terraform.tfvars" ]]; then
        check_file_permissions "$PROJECT_ROOT/terraform.tfvars" "600"
    else
        log_info "No terraform.tfvars file found (this is okay if using other methods)"
    fi
    
    echo
    
    # Check for exposed secrets
    check_for_exposed_secrets
    
    echo
    
    # Check ignore files
    log_info "Checking ignore file coverage..."
    
    local ignore_files=(".gitignore" ".kiro-ignore" ".claude/settings.local.json")
    for ignore_file in "${ignore_files[@]}"; do
        if [[ -f "$PROJECT_ROOT/$ignore_file" ]]; then
            log_info "✓ Found $ignore_file"
        else
            log_warn "Missing $ignore_file"
        fi
    done
    
    echo
    log_info "Credential validation completed"
    echo
    echo "Security recommendations:"
    echo "1. Set secure permissions: chmod 600 for credential files, 700 for secrets/ directory"
    echo "2. Never commit actual credentials to version control"
    echo "3. Use environment variables or the secrets/ directory for actual values"
    echo "4. Regularly rotate API tokens and access keys"
    echo "5. Run this script regularly to validate your security posture"
}

main "$@"