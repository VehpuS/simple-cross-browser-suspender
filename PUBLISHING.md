# Publishing

Releases are built and sent to the three stores by GitHub Actions. Nothing in
the pipeline changes the extension's code: each store gets a zip of the
extension folder exactly as it is in git.

| Store | Source folder | Tool used |
| --- | --- | --- |
| Chrome Web Store | `manifest-v3/` | `curl` + official [Chrome Web Store API v2](https://developer.chrome.com/docs/webstore/using-api) (`scripts/publish-chrome.sh`) |
| Microsoft Edge Add-ons | `manifest-v3/` | `curl` + official [Edge Add-ons API](https://learn.microsoft.com/microsoft-edge/extensions-chromium/publish/api/using-addons-api) (`scripts/publish-edge.sh`) |
| Firefox Add-ons (AMO) | `manifest-v2/` | Mozilla's official [`web-ext sign`](https://extensionworkshop.com/documentation/develop/web-ext-command-reference/#web-ext-sign), pinned version |

The source folder for each store is set in one place, at the top of
`scripts/build.sh`. No third-party GitHub Actions see the store credentials;
the only actions used are GitHub's own `checkout`, `upload-artifact` and
`download-artifact`, pinned to a commit.

## Releasing a new version

1. Bump `"version"` in every `manifest.json` (stores reject a version they
   already have) and merge to `main`.
2. Tag the merge commit with the same version and push the tag:

   ```sh
   git tag v1.2.3
   git push origin v1.2.3
   ```

3. The **Release** workflow then:
   - builds the zips and checks their versions match the tag,
   - creates a GitHub release with the zips and a `SHA256SUMS` file,
   - uploads to each store and submits it for review (one job per store).

Each store still reviews the submission; it goes live when they approve it.

To retry one store (e.g. after fixing an expired key), open
**Actions > Release > Run workflow**, pick the tag, and set `stores` to just
that store, e.g. `edge`.

Chrome and Edge refuse a new submission while the previous one is still in
review (AMO just queues it). Either wait for the review and use **Re-run failed
jobs** on the release run, or, for Chrome only, run the workflow by hand with
`stores` = `chrome` and **replace_pending_review** ticked: it cancels the
pending review and submits the new version instead. Edge's API has no cancel
call, so for Edge cancel in Partner Center or wait.

## Releasing the agent skill

The skill in `skills/suspend-tabs/` has its own version, separate from the
extension's. To release a change, raise the version in both `SKILL.md` and
`.claude-plugin/marketplace.json` and merge to `main`: the **Publish the agent
skill** workflow tags it `skill-vX.Y.Z` and makes a GitHub release. Nothing is
sent to the browser stores.
[VehpuS.github.io](https://github.com/VehpuS/VehpuS.github.io) picks the new
version up from `main` in its daily build and serves it under
`/.well-known/agent-skills/`.

## One-time setup: secrets

Add these under **Settings > Secrets and variables > Actions**. You can add
them as repository secrets, or (stricter) as secrets of the matching
environment under **Settings > Environments**, so only that store's job can
read them. Adding yourself as a *required reviewer* on an environment makes
every release wait for your click before anything is sent to that store.

### Chrome Web Store (environment `chrome-web-store`)

| Secret | Where to get it |
| --- | --- |
| `CWS_PUBLISHER_ID` | [Developer Dashboard](https://chrome.google.com/webstore/devconsole) > Account (publisher ID) |
| `CWS_CLIENT_ID` | Google Cloud console: enable the *Chrome Web Store API*, then create an OAuth client ID of type *Web application* with redirect URI `https://developers.google.com/oauthplayground` |
| `CWS_CLIENT_SECRET` | Same OAuth client |
| `CWS_REFRESH_TOKEN` | [OAuth Playground](https://developers.google.com/oauthplayground): gear icon > *Use your own OAuth credentials* (paste the client above), authorize scope `https://www.googleapis.com/auth/chromewebstore` with the publisher account, then *Exchange authorization code for tokens*. Publish the OAuth consent screen to *In production*, or the token expires after 7 days. |

The extension ID (`foejeakhjndjjodhmcieiihikcdpciak`) is public and set in the workflow.

### Microsoft Edge Add-ons (environment `edge-add-ons`)

| Secret | Where to get it |
| --- | --- |
| `EDGE_PRODUCT_ID` | Partner Center > the extension > Extension overview (Product ID, a GUID; not the store URL id) |
| `EDGE_CLIENT_ID` | Partner Center > Microsoft Edge > Publish API > Create API credentials |
| `EDGE_API_KEY` | Same page. API keys expire after a few months; renew there when the job fails with 401. |

### Firefox Add-ons (environment `firefox-add-ons`)

| Secret | Where to get it |
| --- | --- |
| `AMO_JWT_ISSUER` | [AMO Developer Hub > Manage API Keys](https://addons.mozilla.org/developers/addon/api/key/) (JWT issuer) |
| `AMO_JWT_SECRET` | Same page (JWT secret) |

The Firefox `manifest.json` must contain
`browser_specific_settings.gecko.id` set to the add-on's existing AMO id
(the `guid` field at
<https://addons.mozilla.org/api/v5/addons/addon/simple-suspender/>).
Without it AMO would create a new listing, so the job stops with an error
instead.

## Verifying a release (reproducible builds)

`scripts/build.sh` produces the same bytes every time for the same commit:
only git-tracked files, sorted, with fixed timestamps and permissions. CI
builds twice on every push and fails if the two differ.

To check a release yourself:

```sh
git checkout v1.2.3
scripts/build.sh
sha256sum -c <(curl -sL https://github.com/VehpuS/simple-cross-browser-suspender/releases/download/v1.2.3/SHA256SUMS)
```

To check what a store actually serves, download the package it hands out
(the `.crx` from Chrome/Edge, the `.xpi` from AMO) and compare it with the
source folder or the release zip:

```sh
scripts/verify-package.sh simple-suspender.xpi manifest-v2
scripts/verify-package.sh simple-suspender.crx dist/simple-suspender-chrome-1.2.3.zip
```

Stores add their own signature folders (`_metadata/` for Chrome and Edge,
`META-INF/` for Firefox); those are ignored, and every other file must match
exactly.
