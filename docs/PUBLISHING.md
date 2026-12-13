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

## 2. Website Hosting (Vercel & GitHub Pages)
- **Primary Website (Vercel):** `https://bhasavyas.vercel.app/` (root directory set to `docs`).
- **Mirror (GitHub Pages):** `https://dhigveerrajug.github.io/BhasaVyas/` (`Settings → Pages → Branch: main / /docs`).

## 3. Google Search Indexing
1. Open [Google Search Console](https://search.google.com/search-console) and add `https://bhasavyas.vercel.app/` as a URL-prefix property.
2. Verify ownership using the HTML tag or DNS/Vercel verification.
3. Submit `https://bhasavyas.vercel.app/sitemap.xml` under **Sitemaps** and request indexing for `/`.
