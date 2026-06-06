# Contributing

Thanks for helping improve CS2 Diagnostic Pack.

## Useful Contributions

- Safer diagnostic collection defaults
- Better Windows compatibility
- More precise CS2, Steam, GPU, and overlay detection
- Clearer explanations for non-technical users
- Privacy review and data minimization

## Before Sending a Pull Request

1. Keep the tool transparent and consent-based.
2. Do not add remote access, background services, telemetry, or automatic uploads.
3. Do not collect passwords, browser data, screenshots, private documents, or memory dumps.
4. Update `README.md` and `README_繁中.md` if the collection scope changes.
5. Use small, reviewable changes.

## Local Review

On Windows, run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Collect-CS2Diagnostics.ps1
```

Review the generated ZIP before sharing logs or examples.

