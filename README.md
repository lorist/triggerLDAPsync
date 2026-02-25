# Pexip LDAP Sync Trigger (PowerShell 7)

This project contains a specialized PowerShell script to automate the synchronization of Active Directory users and Virtual Meeting Rooms (VMRs) into a Pexip Infinity Management Node.

## Overview

The `triggerLDAPsync.ps1` script performs a secure, automated handshake with the Pexip API using **OAuth2 with JWT Bearer Authentication**. It is optimized for **ES256 (Elliptic Curve)** private keys, ensuring a high-security integration.

### Key Features
* **Secure Authentication:** Uses an Elliptic Curve (`.pem`) private key for ES256 signing.
* **Anti-Replay Security:** Includes a unique `jti` claim (UUID) for every request.
* **Real-time Monitoring:** Polls the `/api/admin/status/v1/conference_sync/` endpoint.
* **Comprehensive Metrics:** Reports Created/Updated/Deleted counts for Users, VMRs, and Devices.
* **Rotating Logs:** Local audit trail (`pexip_sync.log`) that auto-rotates at 1MB.

---

## Configuration

Update these variables within `triggerLDAPsync.ps1`:

| Variable | Description |
| :--- | :--- |
| `$fqdn` | Management Node FQDN (e.g., pexip.example.com). |
| `$clientId` | The Client ID from Pexip OAuth2 Client settings. |
| `$privateKeyPath` | Path to your `.pem` key (e.g., `my-oauth.pem`). |
| `$templateId` | The ID of the Sync Template to trigger (usually `5`). |
| `$maxLogSizeMB` | File size limit for log rotation (default: `1`). |

---

## Usage

Run the script manually via PowerShell 7:

```powershell
.\triggerLDAPsync.ps1

---

## Scheduling Automation
To automate the sync (e.g., every 4 hours), create a Windows Scheduled Task:

Program: pwsh.exe

Arguments: -ExecutionPolicy Bypass -File "C:\Path\To\triggerLDAPsync.ps1"