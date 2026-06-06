# Security Policy

## Reporting a Vulnerability

Please open a GitHub issue for privacy, collection-scope, or safety concerns that do not expose sensitive information.

If a report would include private details, do not paste diagnostic ZIP contents into a public issue. Describe the risk at a high level and share only the minimum reproduction steps needed.

## Scope

This project is a diagnostic collector. Security and privacy issues include:

- Collecting data beyond the documented scope
- Copying private files unintentionally
- Making changes to system, Steam, or CS2 settings
- Creating background persistence
- Encouraging unsafe remote-control workflows

## Design Rules

- The tool must remain transparent and inspectable.
- Collection must be manually started by the PC owner.
- The generated ZIP must be manually shared by the PC owner.
- The tool must not install remote access software.
- The tool must not change game or system settings.

