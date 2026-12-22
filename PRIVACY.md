# Privacy Policy

Simple Suspender does not collect, store, or share any user data.

- It has no analytics, tracking, accounts or remote code, and it makes no network requests of its own.
- When you suspend a tab, the extension changes that tab's address to `https://localhost:0/#<original address>`. The original address stays in your browser, in that tab. The extension does not keep it anywhere else or send it anywhere.
- It asks only for the `activeTab` and `contextMenus` permissions, so it can act on the tab you click it in and add its right-click menu item.

The full source code is in this repository.

Questions: [open an issue](https://github.com/VehpuS/simple-cross-browser-suspender/issues).
