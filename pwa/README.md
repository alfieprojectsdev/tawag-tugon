# Tawag-Tugon web app (for iPhones)

The same contact list as the Android app, as a page people add to their Home Screen. It works offline after the first visit. It exists so iPhone users have something; Android users should still get the APK, which also skips the dialer chooser and has the long-press sheet.

Served from the `gh-pages` branch at https://alfieprojectsdev.github.io/tawag-tugon/.

## Update after changing numbers

The Android app's `tawag_tugon_app/lib/seed_data.dart` is the source of truth.

```powershell
uv run --no-project --with pillow python pwa/build.py
```

That rewrites `contacts.json` and `sw.js`. Rerun it after any change to `index.html` too: the offline cache name is a hash of the served files, and an unchanged name means phones keep the old copy.

## Deploy

First time only: create the `gh-pages` branch with nothing in it but a `.nojekyll` file, and set GitHub Pages to serve that branch's root (repo Settings → Pages).

```powershell
git switch --orphan gh-pages
New-Item .nojekyll -ItemType File
git add .nojekyll
git commit -m "Start gh-pages"
git push -u origin gh-pages
git switch main
```

Every deploy:

```powershell
git worktree add ..\tawag-tugon-pages gh-pages
Copy-Item pwa\index.html, pwa\contacts.json, pwa\manifest.webmanifest, pwa\sw.js ..\tawag-tugon-pages\ -Force
Copy-Item pwa\icons ..\tawag-tugon-pages\ -Recurse -Force
```

Then commit and push in `..\tawag-tugon-pages`. The branch has a `.nojekyll` file so GitHub Pages serves the files as they are.

## Known limits on iPhone

- The local after a trunkline (`tel:0289884242,,8038`) depends on iOS keeping the commas from a web link. Not yet tested on an iPhone; the detail sheet tells people to type the local themselves if it doesn't go through.
- iOS shows a "Call?" confirmation for every `tel:` link from a web page. That can't be removed from a web app.
- Safari has no install button, so the page shows a one-time tip about Share → Add to Home Screen.
