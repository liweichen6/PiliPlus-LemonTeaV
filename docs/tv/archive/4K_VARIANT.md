# PiliPlus TVP, the Video Plane Variant

`variant/4k-passthrough` is `main` plus M16: 4K on the TV's video plane (`4K 视频直通`). It's a separate app, built by hand, with no releases and no update check.

> **Retired** (the user, 2026-11-19, in `M17.12`; frozen since 2026-11-15). M17 made ExoPlayer the TV's player on `main`: it plays 4K and 2K+ live on the video plane, with real HDR and Dolby Vision, and doesn't rest on media_kit's internals. Nothing more goes on this branch, and `main` is no longer merged into it.
>
> * **The code stays reproducible.** The tag `archive/4k-passthrough` marks the variant's last commit, `528d925e4` (`main` of 2026-11-09 plus M16). The branch was deleted on 2026-11-28, and the tag keeps the commit. To build the variant again, recreate the branch from the tag (`git push origin 'archive/4k-passthrough^{commit}:refs/heads/variant/4k-passthrough'`), then follow "Building" below.
> * **Where it's described.** That commit's `ARCHITECTURE.md` (§2.14, invariant `C24`), `REVIEW.md` and READMEs describe its code. M16 in [`PLAN.md`](../PLAN.md) and [`PROGRESS.md`](../PROGRESS.md) has its history and decisions.
> * **Don't merge `main` into it.** Since M17, `main` hooks the same files to put ExoPlayer on the plane, so a merge would leave two players competing for it. To bring the variant back, start from the tag, port M16 onto today's `main` on purpose, and pass the device check below.
>
> Whether to uninstall PiliPlus TVP from the TV is the user's call. The rest of this page describes the variant as it was.

**Why it's separate** (the user's decision, 2026-10-31): `main` merges upstream and publishes automatically, and CI has no TV. Upstream changes the code this path relies on often: `media_kit_video` moved 15 times in six months, and `androidAttachSurfaceAfterVideoParameters` changed on 2026-10-10. On this path, a change that still compiles could put 4K60 back on the GPU, which shuts `<physical-tv>` down. So this branch only moves when someone has checked it on a TV.

## What Differs From `main`

| | `main` | `variant/4k-passthrough` |
| :--- | :--- | :--- |
| App | `PiliPlus TV`, `com.lemontea.piliplus.tv` | `PiliPlus TVP`, `com.lemontea.piliplus.tv.passthrough` |
| 4K video & 2K+ live on `<physical-tv>` | Freezes, can shut the TV down | Plays on the video plane |
| `4K 视频直通` | Doesn't exist | On by default |
| Follows upstream | Automatically | When someone merges `main` |
| APKs | Releases here, automatic | Artifacts of a manual Actions run, kept 90 days |
| Update check | This repository's releases | Off, and a manual check says where the APK is |

* **Its own application ID**: the two apps keep separate data. With one ID, going back to the normal app would keep a stored 4K default on a build with no video plane. Each needs its own login.
* **No releases**: the normal app's updater offers `releases[0]` of this repository, drafts aside, even a pre-release. That code is on users' TVs and can't be changed, so a variant release here would be offered to all of them. Artifacts never reach it.
* **No update check**: the only releases it could find are the normal app's, which would install beside it, not over it.
* `-Pdev` builds stay `PiliPlus TV dev`, `com.lemontea.piliplus.tv.dev`, on either branch.

## Updating From `main` (Before It Retired)

No longer done: see the note at the top. Never merge this branch into `main`.

1. `git merge main`. Conflicts should be small: the hooks in `lib/plugin/pl_player/controller.dart`, `lib/plugin/pl_player/view/view.dart`, `lib/pages/live_room/controller.dart` and `lib/pages/setting/models/video_settings.dart`, the identity lines in `android/app/build.gradle.kts`, the update hook in `lib/utils/update.dart`, and `tv-checks.yml`.
2. Check what moved:

   ```bash
   git diff HEAD~1 HEAD -- pubspec.lock | grep -A3 -E '^.  media_kit'
   ```

   Keep `videoPlane?.configuration` ahead of the texture configuration in `_initPlayer`. Read `android_video_controller/real.dart` in `media_kit_video` if it moved: with `androidAttachSurfaceAfterVideoParameters: true` and a `vo` other than `gpu`, it must still never set `wid` or `vo`.
3. Apply the patches, run analyze and the TV tests, and build `-Pdev`.
4. Pass the device check below on `<physical-tv>`, on the `plane` guard from [`tool/tv_m16/run.sh`](https://github.com/liweichen6/PiliPlus-LemonTeaV/blob/archive/4k-passthrough/tool/tv_m16/run.sh).
5. Push. A push runs nothing here, so start a build as below.

## Docs on Both Branches

* **The same on both**: `PLAN.md`, `PROGRESS.md`, this file and `PLAYBACK_PARAMETERS.md`. Change them on `main` first, in a Markdown-only pull request, which publishes no release. Then merge `main` here.
* **Different on purpose**: `README*`, `docs/tv/README*`, `ARCHITECTURE.md` and `REVIEW.md` describe the code on their own branch, so they differ where the code does.

## Device Check

The short list. M16.3 in [`PLAN.md`](../PLAN.md) has the full one. Ask before the first 4K60 run of a session.

| Check | Pass |
| :--- | :--- |
| 1080p first | The decoder logs `hwRender:1, gdec:0`. No 4K60 until it does |
| 4K60 AVC and AV1, 10 minutes each, warm TV | No freeze, ANR or shutdown; layer stays `DEVICE` |
| Home and back, TV sleep and back, at 4K60 | Playing again within about 10 s |
| Next-video, split-screen and fullscreen | New decoder with `hwRender:1`; right rect |
| Live room opened directly (`原画` and 2K/4K) | Plays on the plane with `hwRender:1, gdec:0`; layer stays `DEVICE` |
| Open a 4K video from a live room | Plays on the plane with `hwRender:1, gdec:0` |
| Turn the setting off with stored >1080p defaults | Video opens at 1080P60 and live resets to `原画` |
| `dumpsys -t 6 media.player` afterwards | Answers in under a second |

## Building

The branch no longer exists (2026-11-28): recreate it from `archive/4k-passthrough` as in the note at the top, and enable **Build PiliPlus TVP** in Actions if it's disabled. Then, only after the device check, on the commit that passed it:

1. In this repository's **Actions** tab, open **Build PiliPlus TVP** and press **Run workflow**.
2. Under **Use workflow from**, pick `variant/4k-passthrough`. It defaults to `main`, and a run on any other branch fails at once and builds nothing.
3. The run does the TV checks, then the build. A red check means no APK.
4. Download `PiliPlus-TVP-Android-<run number>` from the run's page. It needs a GitHub login, and GitHub keeps it for 90 days.

From a shell, the same run:

```bash
gh workflow run tv-variant-build.yml --ref variant/4k-passthrough
```

GitHub only offers **Run workflow** for a file on the default branch, so `tv-variant-build.yml` is on `main` too. A run uses the copy on its own branch, so the one on `main` only provides the button. Changing that copy publishes a normal release, because it isn't Markdown.

The signing secrets are the ones `tv-sync-build.yml` already uses. Nothing else needs setting up.
