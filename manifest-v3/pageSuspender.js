const suspendPrefix = "https://localhost:0/#";

const toggleSuspendUrl = (pageUrl) =>
  pageUrl.startsWith(suspendPrefix)
    ? pageUrl.replace(suspendPrefix, "")
    : `${suspendPrefix}${pageUrl}`;

if (chrome) {
  chrome.action.onClicked.addListener((tab) => {
    chrome.tabs.update(tab.id, { url: toggleSuspendUrl(tab.url) });
  });
  chrome.runtime.onInstalled.addListener(() => {
    chrome.contextMenus.create({ id: "toggle-suspend", title: "Suspend / unsuspend tab", contexts: ["page"] });
  });
  chrome.contextMenus.onClicked.addListener((info, tab) => {
    chrome.tabs.update(tab.id, { url: toggleSuspendUrl(tab.url) });
  });
} else if (browser) {
  browser.browserAction.onClicked.addListener((tab) => {
    browser.tabs.update(tab.id, { url: toggleSuspendUrl(tab.url) });
  });
  browser.runtime.onInstalled.addListener(() => {
    browser.contextMenus.create({ id: "toggle-suspend", title: "Suspend / unsuspend tab", contexts: ["page"] });
  });
  browser.contextMenus.onClicked.addListener((info, tab) => {
    browser.tabs.update(tab.id, { url: toggleSuspendUrl(tab.url) });
  });
}
