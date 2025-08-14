#!/bin/bash

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
PLAN_DIR="$PROJECT_ROOT/plans"
LOG_DIR="$PROJECT_ROOT/logs"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
PLAN_FILE="$PLAN_DIR/tfplan_$TIMESTAMP.out"
LOG_FILE="$LOG_DIR/validation_$TIMESTAMP.log"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Functions
log() {
    echo -e "${BLUE}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1" | tee -a "$LOG_FILE"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE"
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1" | tee -a "$LOG_FILE"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1" | tee -a "$LOG_FILE"
}

# Create necessary directories
mkdir -p "$PLAN_DIR" "$LOG_DIR"

# Change to project root
cd "$PROJECT_ROOT"

log "Starting Terraform validation process..."
log "Project root: $PROJECT_ROOT"
log "Plan file: $PLAN_FILE"
log "Log file: $LOG_FILE"

# Check if terraform.tfvars exists
if [ ! -f "terraform.tfvars" ]; then
    warning "terraform.tfvars not found. Using default values from variables."
    warning "Consider copying terraform.tfvars.example to terraform.tfvars and customizing it."
fi

# Step 1: Format check
log "Step 1: Checking Terraform formatting..."
if terraform fmt -check=true -diff=true >> "$LOG_FILE" 2>&1; then
    success "Terraform formatting is correct"
else
    error "Terraform formatting issues found. Run 'terraform fmt' to fix."
    log "Running terraform fmt to fix formatting..."
    terraform fmt >> "$LOG_FILE" 2>&1
    warning "Formatting has been automatically fixed"
fi

# Step 2: Validate configuration
log "Step 2: Validating Terraform configuration..."
if terraform validate >> "$LOG_FILE" 2>&1; then
    success "Terraform configuration is valid"
else
    error "Terraform validation failed"
    terraform validate
    exit 1
fi

# Step 3: Initialize (if needed)
log "Step 3: Initializing Terraform..."
if terraform init -input=false >> "$LOG_FILE" 2>&1; then
    success "Terraform initialization completed"
else
    error "Terraform initialization failed"
    terraform init -input=false
    exit 1
fi

# Step 4: Generate plan
log "Step 4: Generating Terraform plan..."
if terraform plan -input=false -out="$PLAN_FILE" -detailed-exitcode >> "$LOG_FILE" 2>&1; then
    PLAN_EXIT_CODE=$?
    case $PLAN_EXIT_CODE in
        0)
            success "No changes detected in plan"
            ;;
        2)
            success "Plan generated successfully with changes"
            ;;
        *)
            error "Terraform plan failed with exit code $PLAN_EXIT_CODE"
            exit 1
            ;;
    esac
else
    PLAN_EXIT_CODE=$?
    if [ $PLAN_EXIT_CODE -eq 2 ]; then
        success "Plan generated successfully with changes"
    else
        error "Terraform plan failed with exit code $PLAN_EXIT_CODE"
        terraform plan -input=false
        exit 1
    fi
fi

# Step 5: Show plan summary
log "Step 5: Plan summary:"
terraform show -no-color "$PLAN_FILE" | tee -a "$LOG_FILE"

# Step 6: Security check (if tfsec is available)
if command -v tfsec >/dev/null 2>&1; then
    log "Step 6: Running security scan with tfsec..."
    if tfsec . >> "$LOG_FILE" 2>&1; then
        success "Security scan passed"
    else
        warning "Security scan found issues. Check log for details."
    fi
else
    warning "tfsec not found. Skipping security scan. Install with: brew install tfsec"
fi

# Step 7: Cost estimation (if infracost is available)
if command -v infracost >/dev/null 2>&1; then
    log "Step 7: Generating cost estimate..."
    COST_FILE="$LOG_DIR/cost_estimate_$TIMESTAMP.json"
    if infracost breakdown --path . --format json --out-file "$COST_FILE" >> "$LOG_FILE" 2>&1; then
        success "Cost estimate generated: $COST_FILE"
        infracost breakdown --path . >> "$LOG_FILE" 2>&1
    else
        warning "Cost estimation failed. Check infracost configuration."
    fi
else
    warning "infracost not found. Skipping cost estimation. Install from: https://www.infracost.io/docs/#quick-start"
fi

# Summary
log "=== Validation Summary ==="
log "Plan file saved: $PLAN_FILE"
log "Log file saved: $LOG_FILE"
log "Timestamp: $TIMESTAMP"

# Clean up old plans and logs (keep last 10)
log "Cleaning up old files..."
find "$PLAN_DIR" -name "tfplan_*.out" -type f | sort -r | tail -n +11 | xargs -r rm -f
find "$LOG_DIR" -name "validation_*.log" -type f | sort -r | tail -n +11 | xargs -r rm -f
find "$LOG_DIR" -name "cost_estimate_*.json" -type f | sort -r | tail -n +11 | xargs -r rm -f

success "Terraform validation completed successfully!"
log "To apply the plan, run: terraform apply \"$PLAN_FILE\""