// Suspends / unsuspends the current tab by moving its URL behind (or out of)
// a hash on an address that never loads. Nothing is sent anywhere: the part
// after "#" stays in the browser.
const suspendPrefix = "https://localhost:0/#";

const toggleSuspendUrl = (pageUrl) =>
  pageUrl.startsWith(suspendPrefix)
    ? pageUrl.slice(suspendPrefix.length)
    : `${suspendPrefix}${pageUrl}`;

// Firefox exposes `browser`, Chromium browsers expose `chrome`.
const api = globalThis.browser ?? globalThis.chrome;
// Manifest V3 uses `action`, Manifest V2 uses `browserAction`.
const action = api.action ?? api.browserAction;

action.onClicked.addListener((tab) => {
  if (tab.url) {
    api.tabs.update(tab.id, { url: toggleSuspendUrl(tab.url) });
  }
});
