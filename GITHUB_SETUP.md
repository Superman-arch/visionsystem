# GitHub Repository Setup

Follow these steps to push your Vision System to GitHub:

## 1. Create GitHub Repository

1. Go to [GitHub](https://github.com) and sign in
2. Click the **+** icon in the top right corner
3. Select **"New repository"**
4. Configure your repository:
   - **Repository name**: `vision-system` (or your preferred name)
   - **Description**: "AI Vision System with Jetson Nano support for real-time object detection"
   - **Visibility**: Choose Public or Private
   - **DO NOT** initialize with README, .gitignore, or license (we already have these)
5. Click **"Create repository"**

## 2. Push to GitHub

After creating the repository, GitHub will show you instructions. Use these commands:

```bash
# Add your GitHub repository as remote origin
# Replace 'yourusername' with your GitHub username
git remote add origin https://github.com/yourusername/vision-system.git

# Verify the remote was added
git remote -v

# Push to GitHub
git push -u origin main
```

If you're using SSH instead of HTTPS:
```bash
git remote add origin git@github.com:yourusername/vision-system.git
git push -u origin main
```

## 3. Configure GitHub Actions

The GitHub Actions workflows will run automatically when you push. To ensure they work properly:

1. Go to your repository on GitHub
2. Click on **Settings** → **Actions** → **General**
3. Under "Workflow permissions", select:
   - **Read and write permissions**
   - **Allow GitHub Actions to create and approve pull requests**
4. Click **Save**

## 4. Set Up Container Registry (Optional)

To use GitHub Container Registry for Docker images:

1. Go to **Settings** → **Secrets and variables** → **Actions**
2. Create a new repository secret:
   - Name: `GITHUB_TOKEN` (if using custom token)
   - Value: Your GitHub Personal Access Token with `write:packages` scope

## 5. Configure Branch Protection (Recommended)

To protect your main branch:

1. Go to **Settings** → **Branches**
2. Click **"Add rule"**
3. Enter `main` as the branch name pattern
4. Select desired protections:
   - ✅ Require a pull request before merging
   - ✅ Require status checks to pass before merging
   - ✅ Require branches to be up to date before merging
5. Click **"Create"**

## 6. Enable GitHub Pages for Documentation (Optional)

1. Go to **Settings** → **Pages**
2. Source: Deploy from a branch
3. Branch: `main` → `/docs` folder
4. Click **Save**

## 7. Add Jetson-Specific Tags

After pushing, create a release for Jetson users:

```bash
# Create and push a tag
git tag -a v1.0.0-jetson -m "Initial Jetson Nano release"
git push origin v1.0.0-jetson
```

## 8. Update README Links

After pushing, update the README.md file to replace placeholder URLs:

1. Replace `yourusername` with your actual GitHub username in:
   - Docker image URLs
   - Issue/Discussion links
   - Any other GitHub URLs

```bash
# Example: Update Docker image references
sed -i 's/yourusername/YOUR_ACTUAL_USERNAME/g' README.md
git add README.md
git commit -m "Update GitHub URLs with actual username"
git push
```

## Troubleshooting

### Authentication Issues
If you encounter authentication problems:
```bash
# For HTTPS, use personal access token
git config --global credential.helper cache
# When prompted for password, use your GitHub Personal Access Token

# For SSH, add your SSH key to GitHub
ssh-keygen -t ed25519 -C "your_email@example.com"
cat ~/.ssh/id_ed25519.pub
# Copy and add to GitHub Settings → SSH and GPG keys
```

### Push Rejected
If your push is rejected:
```bash
# Fetch and merge remote changes
git fetch origin
git merge origin/main
# Or force push if you're sure (use with caution)
git push -f origin main
```

## Next Steps

After successfully pushing to GitHub:

1. **Share with Jetson Community**: Post in NVIDIA Developer Forums
2. **Create Wiki**: Document detailed usage examples
3. **Set Up Discussions**: Enable GitHub Discussions for Q&A
4. **Add Badges**: Update README with build status badges
5. **Create Templates**: Add issue and PR templates

## Quick Commands Reference

```bash
# Check current remote
git remote -v

# Change remote URL if needed
git remote set-url origin NEW_URL

# View recent commits
git log --oneline -5

# Create a new branch for features
git checkout -b feature/new-feature

# Push new branch
git push -u origin feature/new-feature

# Create pull request
# Use GitHub web interface or GitHub CLI:
gh pr create --title "Add new feature" --body "Description"
```

## Continuous Deployment to Jetson

For automatic deployment to your Jetson Nano:

1. Set up a self-hosted runner on your Jetson
2. Create a deployment workflow
3. Use webhook or polling for updates

See `.github/workflows/` for workflow examples.