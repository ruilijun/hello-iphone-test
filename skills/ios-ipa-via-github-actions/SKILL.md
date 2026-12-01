---
name: ios-ipa-via-github-actions
description: Build an unsigned .ipa from a Python or Swift/iOS source project using GitHub Actions, for sideloading with TrollStore. Use when the user asks to package an app into an .ipa, wants an iOS version of a desktop or script project, or needs a GitHub Actions build that produces an installable iOS package.
---

# Build an .ipa via GitHub Actions

Goal: produce a real `X.ipa` whose payload is `Payload/<Name>.app/`, so the user can sideload it (TrollStore signs on install). No Apple developer account, no local Mac, no code signing.

## Critical pitfalls

These caused every failure in the original session. Check them before blaming anything else.

1. **Never write files with a UTF-8 BOM.** On Windows, `[System.IO.File]::WriteAllText($p, $t, [System.Text.Encoding]::UTF8)` emits a BOM. Xcode's OpenStep plist parser then reports `missing semicolon in dictionary on line <last line>`, and the adjacent JSON error says `did not start with array or object ... line 1, column 3` - column 3 is exactly where the 3-byte BOM ends. Use `apply_patch`, or `New-Object System.Text.UTF8Encoding($false)`. Before pushing, read the first 3 bytes of every text file and confirm they are not `EF BB BF`.
2. **Do not build with `-scheme`.** A hand-written `.xcodeproj` has no shared scheme and `xcodebuild -scheme` fails with "does not contain a scheme named ...". Use `-target <Name>`.
3. **Do not add project generators** (XcodeGen, Tuist, Ruby `xcodeproj`, in-workflow project rewriting) for a simple app. They are extra failure surfaces; the hand-written project file works once the BOM is gone.
4. A `project.pbxproj` needs the `// !$*UTF8*$!` header, `objectVersion = 56`, a classic OpenStep plist body, and balanced braces. Declare every `.swift` file in `PBXFileReference`, `PBXBuildFile`, and the target's `PBXSourcesBuildPhase`.
5. **Long `+` chains inside `Text(...)` blow the type checker.** `error: the compiler is unable to type-check this expression in reasonable time` points at the enclosing view, not the string. Six or more concatenated fragments with `String(format:)` / helper calls is enough. Move each such line into a small `private func xxxLine(_ b: Bet) -> String` and pass that to `Text(...)`; the closure around `CardBox { ... }` is what actually times out.
6. **A workflow that dies in 1-2 seconds, or never gets a runner, is capacity - not your code.** `conclusion: cancelled` with no steps, or the annotation "The job was not acquired by Runner of type hosted", means GitHub could not hand out a macOS machine. Retry; switching `runs-on` from a retired image such as `macos-14` to `macos-15` often fixes it. `startup_failure` with zero jobs means the workflow itself was rejected (bad YAML, disallowed action, or a permission the repo policy forbids).

## Recipe

1. Lay out `Sources/**/*.swift`, `<Name>/Info.plist`, `<Name>.xcodeproj/project.pbxproj`, and `.github/workflows/build-ipa.yml`, all BOM-free.
2. `Info.plist` needs `CFBundleExecutable = $(EXECUTABLE_NAME)`, `CFBundleIdentifier = $(PRODUCT_BUNDLE_IDENTIFIER)`, `CFBundleName = $(PRODUCT_NAME)`, `CFBundlePackageType = APPL`, `LSRequiresIPhoneOS`, `MinimumOSVersion`, `UILaunchScreen`, and `UISupportedInterfaceOrientations`. Add `NSAppTransportSecurity > NSAllowsArbitraryLoads` when the app calls plain-HTTP endpoints.
3. Workflow on `macos-15` (`macos-14` was cancelled instantly in practice; if no runner is available, the job queues and eventually fails with "not acquired by Runner"):
   - `xcodebuild -project <Name>.xcodeproj -target <Name> -configuration Release -sdk iphoneos SYMROOT="$PWD/build" CODE_SIGN_IDENTITY="" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build`
   - package: `mkdir -p ipa_payload/Payload`, `cp -R build/Release-iphoneos/<Name>.app ipa_payload/Payload/`, `(cd ipa_payload && zip -qry ../<Name>.ipa Payload)`
   - `actions/upload-artifact@v4` with the `.ipa`.
4. Push, read compiler errors from the job log, fix, push again. The first genuine compilation is where real Swift errors appear.

## App icon

Sideloaded apps still need a real asset catalog; a loose PNG in the bundle is not enough for a clean home-screen icon.

**Do not just downscale the artwork you were given.** Source art is usually a shape on a white or transparent square (a logo inside a circle, an illustration with margins). Pasting that straight in produces a white-cornered tile that looks cheap next to real apps. Build the icon the way iOS expects:

1. Extract the glyph from the source - threshold the near-white (or near-key-colour) pixels *inside* the artwork's bounding shape so the background and the glyph are not confused. Restrict the mask to the inner region (for example `radius * 0.94` of the dominant disc) to keep anti-aliased edges out.
2. Draw a fresh **full-bleed** background in the brand colour across the whole square. A very slight vertical gradient reads as polished; keep it subtle.
3. Centre the glyph and scale it to about **56% of the canvas height**. Smaller looks weak once iOS rounds the corners; larger crowds them.
4. Emit RGB, never RGBA - icons with an alpha channel get composited onto black.

Wire it up:

- Generate the full classic set into `<Name>/Assets.xcassets/AppIcon.appiconset` (20/29/40/60/76/83.5 pt at the appropriate scales, plus the 1024 marketing icon) with a `Contents.json`, and a bare `Contents.json` for the catalog itself. Pillow's `Image.LANCZOS` is good enough, and one file may be reused for two entries that share a pixel size.
- In `project.pbxproj`: a `PBXFileReference` with `lastKnownFileType = folder.assetcatalog`, a `PBXBuildFile`, a `PBXResourcesBuildPhase` registered in the target's `buildPhases`, and `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon` in the target build settings.
- Add `CFBundleIconName = AppIcon` to `Info.plist`. Do not rely on the toolchain injecting it.
- Verify the result, do not assume: the built `.ipa` should contain `Assets.car`, at least one loose `AppIcon*.png`, and a processed `Info.plist` carrying `CFBundleIconName`.

If the user later swaps the artwork, regenerate the whole set rather than reusing the old filenames; leaving stale names behind means `Contents.json` points at files that are no longer there.

## App display name

Set `CFBundleDisplayName` (and `CFBundleName`) to the exact name the user wants on the home screen - a short Chinese name is fine and common. Leave `PRODUCT_NAME` and the bundle identifier alone; renaming the product means touching the executable name in the project file for no benefit.

Chinese names read as mojibake in a GBK Windows console. Verify by comparing codepoints instead of trusting the terminal, for example reading the file back through the GitHub API and checking `val == "\u72ec\u80c6"`.

**Tell the user they must uninstall before reinstalling.** iOS caches both the icon and the display name per bundle identifier, so an overwrite install keeps showing the old ones. Uninstalling wipes the app's container, so any data the app stored locally (a fetched CSV, for instance) is gone and must be re-fetched. Say this before they install, not after they complain.

## Reading results without a browser

- On Windows, `curl` and `git` over HTTPS may fail with `schannel: AcquireCredentialsHandle failed`. That is a machine-wide Windows TLS problem, not a repo problem. Prefer `git -c http.sslBackend=openssl -c http.proxy= -c https.proxy= ...`, or use Python's `urllib` (OpenSSL-backed) against the GitHub REST API.
- Downloading an artifact zip: the redirect to `pipelines.actions.githubusercontent.com` fails if the `Authorization` header is forwarded. Strip `Authorization` on redirect.
- **An artifact is not the `.ipa`.** `actions/upload-artifact` re-zips whatever was uploaded, so the download is a zip whose single member is `X.ipa`. Unzip it (`zipfile` + `shutil.copyfileobj`) and hand that over; keep the two files distinct so you do not ship a zip renamed `.ipa`.
- **Prove the download is the new build, not last round's.** Read the app binary out of the ipa (`z.read("Payload/<Name>.app/Fucai3D")`) and assert the file contains a string literal you just added (a Chinese label works well), then read the packaged `Info.plist` for the bumped `CFBundleShortVersionString`. Both checks catch a stale artifact or a silently ignored push.

## Delivery to the phone

The user installs through TrollStore on the device, so the built file has to be reachable from the phone. Two routes, easiest first:

1. Attach the `.ipa` to a GitHub Release: `POST /repos/{repo}/releases` with `tag_name`, then `POST <upload_url>?name=<file>` with `Content-Type: application/octet-stream`. On the phone the user opens the release page while logged in, taps the asset, and hands the file to TrollStore. This is much easier than unzipping an artifact on iOS.
2. `actions/upload-artifact` - works too, but the user must unzip on the phone first. Keep it as the fallback.

- Non-ASCII asset names do not survive the release upload: `?name=独胆.ipa` lands as `default.ipa`. Use an ASCII filename for the asset and let `CFBundleDisplayName` carry the Chinese name.
- On a private repo, `https://github.com/<repo>/releases/download/<tag>/<file>` returns 404 when called with a bare `Authorization` header - `github.com`'s download route wants a browser session. Verify the upload through the API instead: `GET /repos/{repo}/releases/assets/<id>` with `Accept: application/octet-stream` and `Authorization` stripped on redirect.
- `actions/jobs/<job_id>/logs` returns plain text and is the fastest way to see compile errors.
- **If `git push` keeps failing** with `Recv failure: Connection was reset` or a connect timeout while the REST API works, stop retrying. Commit through the API instead: `GET /git/ref/heads/<branch>` and `/git/commits/<sha>` for the base tree, `POST /git/blobs` (base64) for each changed file, `POST /git/trees` with `base_tree` (plus `"sha": null` entries to delete files), `POST /git/commits`, then `PATCH /git/refs/heads/<branch>`. One clean commit, and it bypasses git's transport entirely. Note that local and remote now hold equivalent-but-different commits; fetch and merge before the next push.

## Deployment target

Keep `IPHONEOS_DEPLOYMENT_TARGET = 15.0` unless the user asks otherwise. To stay compatible with 15.0, avoid `NavigationStack` (needs 16) and prefer `NavigationView`; use `Section(header: Text(...))` rather than `Section("...")`. State the resulting minimum iOS version in the final answer.

## iPhone layout constraints

iPhone 13 is 390 x 844 pt (safe areas: 47 top, 34 bottom). Design against that width.

- Do not place several information cards side by side. Three cards across 390 pt squeeze each to roughly 110 pt, and CJK labels then wrap one character per line. Stack cards full width instead.
- For table-like rows, give every column an explicit width and let exactly one column absorb the remainder. A name column with `maxWidth: .infinity` beside fixed numeric columns stays readable; giving every column `maxWidth: .infinity` collapses the layout.
- Break large view bodies into small subviews or computed properties. A single long expression can trip "the compiler is unable to type-check this expression in reasonable time"; splitting it fixes the build rather than merely tidying the code.
- Someone porting a desktop tool will usually watch for missing data before they watch for layout. When an analysis screen only shows rates or scores, check whether the actual prediction or result the desktop version displayed was dropped in the port.

## Python projects

Wrap in Kivy + Buildozer (`pip install buildozer kivy cython`, then `buildozer ios debug`), then reuse the same packaging and upload tail. Any C-extension dependency must have an arm64 iOS build. If the user only wants to run a script on the phone, say that no .ipa is needed.

## Scraping an HTTP data source from the app

When porting a desktop scraper into the app, three different causes all surface as "no data". Check all three, and never diagnose from the user's screenshot alone - fetch the source yourself first.

1. **The response encoding varies per request.** A site behind several backends may serve UTF-8 one minute and GBK the next. `String(data:encoding:.utf8)` returns nil for GBK, so those pages silently parse as zero rows. When every field you need is ASCII, decode with `.isoLatin1` instead - it never fails and preserves ASCII exactly, whatever the real charset is. Only reach for `CFStringConvertEncodingToNSStringEncoding(GB_18030_2000)` if you actually need the Chinese text.
2. **The crawl gives up too early.** A "stop after 2 empty pages" rule turns one transiently-empty page into a truncated dataset. Distinguish transport errors from pages that legitimately have no rows, retry the former, and tolerate several consecutive empty pages before stopping.
3. **The source's archive is genuinely incomplete.** Probe the real page range before assuming the app is broken. Some sites expose only the most recent N pages and return 404 beyond that, so tell the user the true coverage instead of implying "full history".

Also add an invariant check on any identifier you extract (for instance: a period number must be 6-7 digits and must start with the year of its own date field). Validate the parser against the live response before building, by replicating the logic in a scripting language and printing the first and last extracted records. Records already written by an older, buggier parser stay in the app's store forever unless loading filters them out, so validate on load as well as on merge, and say so when a user reports a leftover odd-looking row.

### Prefer a single bulk file over a paginated listing

Paginated archive pages are the worst kind of source: slow, rate-limited, and quietly truncated. Before writing a page-crawler, check whether the same site publishes one file with everything. For the Chinese welfare lottery 3D game the paginated listing (`kaijiang.zhcw.com/zhcw/html/3d/list_N.html`) looked like the data source, but two better options existed and one of them is a single request:

- `https://kaijiang.500.com/static/info/kaijiang/xml/sd/list.xml` - one ~1 MB XML, `<row expect="2026272" opencode="0,1,5" opentime="2026-10-13 21:15:00"/>`, covering 7779 draws back to `2004001`. This is the full-history source.
- `https://www.cwl.gov.cn/cwl_admin/front/cwlkj/search/kjxx/findDrawNotice?name=3d&pageNo=1&pageSize=30&systemType=PC` - the official JSON API, but its `total` is only ~4777 because it starts in 2013. Useful as a cross-check, not as the archive.

Probing took two minutes and removed an entire class of bug. Always print the earliest and latest record you can obtain from each candidate before choosing.

### Validate a ported algorithm against real data before shipping

You cannot run an iOS simulator from Windows, so the only honest check on a ported algorithm is to re-implement the same logic in a scripting language, run it over the real dataset, and look at the resulting numbers. Mirror the code exactly - same sort order, same tie-breaks, same thresholds - then report the measured hit rate next to the theoretical baseline for the same number of picks.

That check is what catches "the filter is a no-op" and "the filter is worse than random", neither of which shows up in a green build. In one session it revealed that a digit-level filter could never remove anything from a 7-9 digit pool (every digit could reach the target band), and that the final 1-2 digit output scored at exactly the chance rate for that many picks. Both facts were reportable to the user; shipping the UI alone would have implied a predictive power that did not exist.

### Do not hardcode a count derived from the common case

When the input set has more than one shape, the size of every derived set changes with it. A lottery complement pool is 7 digits only when the previous draw had three distinct digits; a pair makes it 8 and a triple makes it 9 (26.6% and 1.05% of real draws respectively, so this is not a rare corner). Compute the size and the matching theory baseline from the actual input, display both, and keep the derivation in one place instead of scattering the literal.
