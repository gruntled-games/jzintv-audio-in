# Releasing: GitHub and itch.io

Every push to this repository builds jzintv-audio-in for Windows, macOS and Linux on GitHub's
machines, for free (public repositories don't pay for GitHub Actions). Pushing a version tag
(`r4`, `r5`, ...) also publishes the three downloads to GitHub Releases and to itch.io.

This page covers the one-time setup, then what to do for each release.

## One-time setup

### 1. The GitHub account and repository
1. The Gruntled Games GitHub account is `gruntled-games`.
2. Create a repository: **+ ▸ New repository**.
   - Name it `jzintv-audio-in`.
   - Make it **Public**. Actions are only free for public repositories, and the GPL wants the
     source out in the open anyway.
   - Leave "Add a README" and the rest unticked.

### 2. Put this folder on GitHub
The repository has about 1,200 files, more than the website's upload box takes, so use
**GitHub Desktop** (free, https://desktop.github.com):
1. Sign in with the Gruntled Games account.
2. **File ▸ Add Local Repository**, and choose this folder. It offers to "create a repository"
   here: accept.
3. Commit everything: type a summary such as "r4" and click **Commit to main**.
4. Click **Publish repository**. Choose the `jzintv-audio-in` name, untick **Keep this code
   private**, and publish.

If you'd rather use Terminal:
```
cd /path/to/jzintv-audio-in
git init -b main && git add . && git commit -m "r4"
git remote add origin https://github.com/gruntled-games/jzintv-audio-in.git
git push -u origin main
```

### 3. Watch the first build
Open the repository's **Actions** tab. The first build takes about 15 minutes, because it builds
SDL2 for each system. After that, SDL2 is cached and builds take a few minutes.
- **If it succeeds:** open the run, and under **Artifacts** download `jzintv-audio-in-windows`,
  `-mac` and `-linux`. These are test builds you can try before releasing.
- **If a system fails:** its `build-log-...` artifact has the compiler's messages. Send it to me
  along with the step that failed.

### 4. itch.io
1. **Create the page.** On itch.io, **Create new project**:
   - Kind: **Downloadable**.
   - The page's address is its "project URL". `chroma-organ` is assumed below.
   - Save it as a draft for now.
2. **Get an API key.** On itch.io, go to **Settings ▸ API keys** and generate one. Keep it secret.
3. **Store the key on GitHub.** In the GitHub repository, go to **Settings ▸ Secrets and variables
   ▸ Actions**:
   - **Secrets** tab: add `BUTLER_API_KEY` = the API key.
   - **Variables** tab: add `ITCH_USER` = your itch.io username (`gruntledgames`, from
     gruntledgames.itch.io) and `ITCH_GAME` = the project URL (`chroma-organ`). The workflow uses
     those two values if you leave them out.

Without the secret, releases still go to GitHub. The itch.io step just says it's not set up.

### 5. The browser version on itch.io (once)
The release also pushes the browser version to the `web` channel. The first time it arrives:
1. On the itch.io page's **Edit** screen, set **Kind of project** to **HTML**. The downloads stay.
2. Next to the `web` upload, tick **This file will be played in the browser**.
3. Under **Embed options**, set the size to about **1000 x 1100**, and tick **Mobile friendly**,
   **Automatically start on page load** (off is fine too) and **Fullscreen button**.
4. Save, and open the page to try it.

## Each release
1. **Update the docs.**
   - Add the version to `CHANGES.md`.
   - Change Chroma Organ's version in `chroma_organ/` and its README if Chroma Organ changed.
   - Commit, and push to GitHub.
2. **Tag the commit.** The tag is the version, such as `r4`.
   - GitHub Desktop: **History**, right-click the commit ▸ **Create Tag**, then **Push origin**.
   - Terminal: `git tag r4 && git push origin r4`.
3. **Wait for the build.** The Actions run builds all three systems and the browser version, makes
   the GitHub release with the zips attached, and pushes them to itch.io. There they go to the
   `windows`, `mac` and `linux` channels (labelled as that platform automatically), `web` (the
   browser version) and `source`.
   - The source goes beside the programs because the GPL asks for it to be offered from the same
     place as them. On itch.io, label the `source` upload something like "Source code (GPL)".
4. **The first time only:** on itch.io, open the page's **Edit** screen. Check the three
   downloads, set the page from draft to **Public**, and save.

If you make the release on GitHub's website instead (**Releases ▸ Draft a new release**, with a
new tag), check the Actions tab. If no run started for the tag, use **Actions ▸ build ▸ Run
workflow** and pick the tag. Either way, the downloads are attached to your release.

## What the downloads contain
`scripts/package.sh` lays each download out like jzintv's own folder, so it can be unzipped over
an existing jzintv:
- `bin/jzintv-audio-in`.
- `rom/`: where the BIOS goes.
- `chroma_organ/`: Chroma Organ.
- The launchers, a README, the licence and a note with the source link.
- `extras/`: jzintv's manual and the test WAV.

## Signing
- **macOS:** the downloads are signed ad hoc, which is free and lets them run on Apple silicon.
  They aren't notarised, so macOS asks people to confirm the first time; the README explains
  how. Notarising needs a paid Apple Developer membership.
- **Windows:** the downloads aren't signed, so SmartScreen may ask once. Code-signing
  certificates cost money too.
