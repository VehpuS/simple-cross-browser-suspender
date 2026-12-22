---
name: suspend-tabs
description: >-
  Suspend open browser tabs to free memory, and restore them later, by editing only the tab's URL (the Simple Suspender
  method). Use when the user asks to suspend, unload, park or restore tabs, says the browser is slow or using too much
  memory because of open tabs, or when you want to put aside tabs you opened and may need again.
license: MIT
metadata:
  version: "1.0.0"
  homepage: https://github.com/VehpuS/simple-cross-browser-suspender
---

# Suspend tabs

A suspended tab shows a small browser error page instead of the site, and its URL still holds the original address.
Nothing needs to be installed. The Simple Suspender extension uses the same URLs, so either can restore the other's
tabs.

- **Suspend:** navigate the tab to `https://localhost:0/#` followed by its full current URL, unchanged (don't encode it).
- **Restore:** navigate the tab to its URL with that leading `https://localhost:0/#` removed.

Example: `https://example.com/a?b=1#c` becomes `https://localhost:0/#https://example.com/a?b=1#c`.

## Before suspending

- **Unsaved work is lost.** Suspending leaves the page, so half-filled forms, drafts and other unsaved state don't come
  back on restore. If a tab may hold any, or is playing media, in a call, uploading or downloading, ask the user first.
- Suspend only the tabs the user asked for, or tabs you opened yourself.
- Skip tabs whose URL already starts with `https://localhost:0/#`, and tabs that aren't `http://` or `https://` pages.

## Checking the result

- The navigation is meant to fail: an error such as `ERR_UNSAFE_PORT` means it worked. Don't retry it.
- Check the tab's address in your browser tool's tab list. Page scripts may report `chrome-error://chromewebdata/`
  instead.
- If the address is still the original one, the browser refused the navigation. Sandboxed cloud browsers may refuse
  localhost addresses. Leave the tab alone; don't try another address or prefix. Suspending is useful in the user's own
  browser (for example Claude in Chrome, or Claude Code driving a local browser), not in a cloud one.
