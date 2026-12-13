# Publishing Updates & Maintaining the Website

## 1. Publishing a New App Release
The website (`docs/index.html`) automatically fetches the latest release from:
`https://api.github.com/repos/DhigveerrajuG/BhasaVyas/releases/latest`
and falls back to:
`https://github.com/DhigveerrajuG/BhasaVyas/releases/download/latest/app-release.apk`.

To publish a new version of **BhasaVyas**:
1. Update [CHANGELOG.md](../CHANGELOG.md) with the release notes.
2. Merge your PR into `main`.
3. Create and push a `v*` version tag:
   ```powershell
   git checkout main
   git pull
   git tag v3.2.0
   git push origin v3.2.0
   ```
4. GitHub Actions ([android-apk.yml](../.github/workflows/android-apk.yml)) will automatically build, sign, and publish `BhasaVyas-v3.2.0.apk` and update the rolling `latest` tag—no manual edits to `docs/index.html` are required.

## 2. Enabling GitHub Pages (One-Time Setup)
1. Open **Settings → Pages** in `DhigveerrajuG/BhasaVyas`.
2. Under **Build and deployment**, set **Source** to **Deploy from a branch**.
3. Select **Branch: `main`** and **Folder: `/docs`**, then click **Save**.
4. The site will be live at `https://dhigveerrajug.github.io/BhasaVyas/`.
