# Push Instructions

## Initial Push to GitHub

The repository is configured with the remote:
```
https://github.com/accessor-io/Juno-Cash-Client.git
```

### First Time Push

```bash
cd juno-cash-installer

# Stage all files
git add .

# Create initial commit
git commit -m "Initial commit: Juno Cash Installation Wizard v1.0.0"

# Push to GitHub (first time)
git push -u origin main
# or if using master branch:
git push -u origin master
```

### Subsequent Pushes

```bash
git add .
git commit -m "Your commit message"
git push
```

## Branch Management

The default branch is `main` (or `master`). To change:

```bash
git branch -M main  # Rename current branch to main
```

## Authentication

If you encounter authentication issues:

1. **HTTPS with Personal Access Token:**
   ```bash
   git remote set-url origin https://YOUR_TOKEN@github.com/accessor-io/Juno-Cash-Client.git
   ```

2. **SSH (if you have SSH keys set up):**
   ```bash
   git remote set-url origin git@github.com:accessor-io/Juno-Cash-Client.git
   ```

## Verify Remote

Check remote configuration:
```bash
git remote -v
```

Should show:
```
origin  https://github.com/accessor-io/Juno-Cash-Client.git (fetch)
origin  https://github.com/accessor-io/Juno-Cash-Client.git (push)
```
