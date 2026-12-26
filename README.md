# MovieBox APK builder — extract from phone → GitHub Action recompile → get all files

This repo pulls the MovieBox APK from your phone, then uses a GitHub Action to
decompile, (optionally patch), recompile, align, and sign it. You download
**all** files — decompiled sources, unsigned APK, and signed APK — as workflow
artifacts.

## Repo layout

```
scripts/extract-moviebox-apk.sh            # run locally: pulls APK from phone
.github/workflows/apk-recompile.yml        # GitHub Action
build/                                     # drop MovieBox_4.0.05.1217.03.apk here
work/                                      # scratch space (created by the Action)
```

## Step 1 — Pull the APK from your phone

`/storage/emulated/0/` is public storage, so **no Shizuku or root is needed**.
Just connect the phone with USB debugging enabled:

```bash
chmod +x scripts/extract-moviebox-apk.sh
./scripts/extract-moviebox-apk.sh
```

This pulls `/storage/emulated/0/MT2/apks/MovieBox_4.0.05.1217.03.apk` into the
current directory. Or specify a custom destination:

```bash
./scripts/extract-moviebox-apk.sh \
  /storage/emulated/0/MT2/apks/MovieBox_4.0.05.1217.03.apk \
  ./build MovieBox.apk
```

Verify the device is visible first: `adb devices`.

## Step 2 — Push the APK to GitHub

```bash
git add build/MovieBox_4.0.05.1217.03.apk
git commit -m "Add MovieBox APK for recompilation"
git push origin main
```

> The APK is large (~100+ MB). Make sure you're comfortable committing it to the
> repo, or use Git LFS if you have many versions.

## Step 3 — Run the GitHub Action

Go to **Actions → "Recompile & sign MovieBox APK" → Run workflow** in the GitHub
UI, or it triggers automatically when you push `build/MovieBox_4.0.05.1217.03.apk`.

The Action:

1. Installs Java 17, apktool, aapt, zipalign, uber-apk-signer.
2. Decompiles the APK to `work/app/` (smali + resources + manifest).
3. Runs a placeholder patch step — edit `work/app/` if you want changes.
4. Recompiles with `apktool b`.
5. Zip-aligns the APK.
6. Signs with uber-apk-signer (embedded debug keystore).
7. Uploads **all files** as artifact `moviebox-all-files` (30-day retention).

## Step 4 — Download all files

From the completed Action run page, download `moviebox-all-files`. It contains:

| File | What it is |
|------|-----------|
| `work/app/` | Full decompiled source (smali, res/, manifest, etc.) |
| `work/MovieBox-unsigned.apk` | Recompiled, zip-aligned, unsigned APK |
| `work/*-debugSigned.apk` | Re-signed APK ready to install |

## Installing the modified APK

Because the APK is re-signed with a new signature, you must
**uninstall the original MovieBox** before installing the modified one, otherwise
Android will reject it with a signature mismatch.

## Applying modifications

To modify the app, edit files under `work/app/` after decompilation:

- `work/app/smali/` — Dalvik bytecode (smali)
- `work/app/res/` — resources (XML, images)
- `work/app/AndroidManifest.xml` — manifest

Then trigger the Action again. To automate this, replace the placeholder patch
step with a `git apply` of a patch branch (see `patch_branch` input).
