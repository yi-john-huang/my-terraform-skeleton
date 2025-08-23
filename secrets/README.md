# Secrets Directory

This directory stores sensitive credentials with restricted access (700 permissions).

## Structure

- `aws/` - AWS credentials and configuration
- `api-tokens/` - API tokens (GitHub, Cloudflare, etc.)
- `local/` - Local development credentials

## Security Notes

- All files in this directory are excluded from Git, Claude Code, and Kiro
- Directory permissions are set to 700 (owner read/write/execute only)
- Use the credential injection scripts in `scripts/` to load secrets securely
- Never commit actual credential files to version control

## Usage

1. Place credentials in appropriate subdirectories
2. Set file permissions to 600: `chmod 600 secrets/aws/credentials`
3. Use environment variable loading scripts for secure access