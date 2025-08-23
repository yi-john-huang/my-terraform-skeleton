#!/bin/bash
# Pre-commit installation and setup script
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

# Check if we're in a git repository
if ! git rev-parse --git-dir > /dev/null 2>&1; then
    log_error "Not in a git repository. Initialize git first:"
    echo "  git init"
    echo "  git add ."
    echo "  git commit -m 'Initial commit'"
    exit 1
fi

# Install pre-commit if not already installed
if ! command -v pre-commit &> /dev/null; then
    log_info "Installing pre-commit..."
    if command -v brew &> /dev/null; then
        brew install pre-commit
    elif command -v pip3 &> /dev/null; then
        pip3 install pre-commit
    elif command -v pip &> /dev/null; then
        pip install pre-commit
    else
        log_error "Could not find package manager to install pre-commit"
        log_info "Please install pre-commit manually:"
        echo "  pip install pre-commit"
        echo "  OR brew install pre-commit"
        exit 1
    fi
else
    log_info "pre-commit is already installed"
fi

# Install detect-secrets if not already installed
if ! command -v detect-secrets &> /dev/null; then
    log_info "Installing detect-secrets..."
    if command -v pip3 &> /dev/null; then
        pip3 install detect-secrets
    elif command -v pip &> /dev/null; then
        pip install detect-secrets
    else
        log_error "Could not find pip to install detect-secrets"
        log_info "Please install detect-secrets manually:"
        echo "  pip install detect-secrets"
        exit 1
    fi
else
    log_info "detect-secrets is already installed"
fi

# Install truffleHog if not already installed
if ! command -v trufflehog &> /dev/null; then
    log_info "Installing trufflehog..."
    if command -v brew &> /dev/null; then
        brew install trufflehog
    else
        log_warn "Could not install trufflehog via brew"
        log_info "Please install trufflehog manually:"
        echo "  brew install trufflehog"
        echo "  OR download from: https://github.com/trufflesecurity/trufflehog/releases"
    fi
else
    log_info "trufflehog is already installed"
fi

cd "$PROJECT_ROOT"

# Install pre-commit hooks
log_info "Installing pre-commit hooks..."
pre-commit install

# Update hooks to latest versions
log_info "Updating pre-commit hooks..."
pre-commit autoupdate

# Run hooks on all files to test
log_info "Running pre-commit on all files to test setup..."
if pre-commit run --all-files; then
    log_info "✓ All pre-commit hooks passed!"
else
    log_warn "Some pre-commit hooks failed. This is normal for the first run."
    log_info "Fix any issues and commit your changes."
fi

echo
log_info "Pre-commit setup completed successfully!"
echo
echo "Pre-commit hooks will now run automatically on every commit."
echo "To manually run hooks: pre-commit run --all-files"
echo "To skip hooks for a commit: git commit --no-verify"
echo
log_warn "IMPORTANT: Never use --no-verify unless you're certain it's safe!"