# Public Repository Checklist

Before pushing this project to a public GitHub repository, verify the following.

## Never commit

- `.pem` / private keys
- AWS access keys
- AWS secret keys
- AWS session tokens
- `.env` files containing credentials
- personal SSH configuration
- credential caches
- temporary AWS CLI output containing secrets

## Safe to document

It is generally fine to document:

- AWS services used
- architecture
- CLI concepts
- sanitized commands
- generic resource names
- region used for the lab
- measured project metrics
- troubleshooting scenarios
- lessons learned

Avoid publishing unnecessary runtime identifiers such as old instance IDs and public IP addresses.

## Recommended `.gitignore`

```gitignore
# Secrets / credentials
*.pem
*.key
.env
.env.*
*_resources.env
credentials
credentials.*
.aws/

# OS/editor files
.DS_Store
Thumbs.db
.vscode/
.idea/

# Temporary files
*.tmp
*.log
```

## Before `git push`

Run:

```bash
git status
```

Then inspect the complete file list:

```bash
git ls-files
```

Search for likely secrets:

```bash
grep -RniE 'AKIA|ASIA|aws_secret|private key|BEGIN RSA PRIVATE KEY|BEGIN OPENSSH PRIVATE KEY' .
```

Do not push if a real credential or private key appears.

## Important

If a private key or credential has already been pushed to a public repository, deleting the file in a later commit is not enough. Treat the credential as compromised and rotate/revoke it.
