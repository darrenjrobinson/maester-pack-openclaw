The managed browser opens pages an agent chose, including untrusted ones. Chrome's sandbox is what stops a malicious page from reaching the rest of the machine. Disabling it with `noSandbox` or `--no-sandbox` is a common shortcut when a browser fails to start.

#### Remediation action

1. Remove `--no-sandbox` and `--disable-setuid-sandbox` from `browser.extraArgs`, and set `browser.noSandbox` to `false`.
2. If the browser will not start, fix the cause instead: on Ubuntu 24.04 and later, use a browser package that has an AppArmor profile.

#### Related links

- [Chromium sandboxing](https://chromium.googlesource.com/chromium/src/+/main/docs/linux/sandboxing.md)

<!--- Results --->
%TestResult%
