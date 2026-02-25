# Pexip LDAP Sync Trigger (PowerShell 7)

This project contains a specialized PowerShell script to automate the synchronization of Active Directory users and Virtual Meeting Rooms (VMRs) into a Pexip Infinity Management Node.

## 1. Pexip Setup Requirements

Before running the script, you must configure an OAuth2 Client on your Pexip Management Node as per the [Pexip Documentation](https://docs.pexip.com/admin/managing_API_oauth.htm).

### Create an Administrator Role
1. Go to **Users & Devices > Administrator roles**.
2. Create a role with at least **Read** and **Write** permissions for:
   * `Conference sync templates`
   * `Conference sync status`

### Create the OAuth2 Client
1. Go to **Users & Devices > OAuth2 Clients** and select **Add OAuth2 client**.
2. **Client name:** Enter a descriptive name (e.g., `AD_Sync_Automation`).
3. **Role:** Select the Administrator role created above.
4. **Save:** Once you click Save, Pexip will display a **Client ID** and a **Private Key**.
5. **IMPORTANT:** Copy the **Private Key** immediately and save it as a `.pem` file (e.g., `my-oauth.pem`) in your script directory. You cannot retrieve this key again once you navigate away from the page.

---

## 2. Configuration

Update these variables within `triggerLDAPsync.ps1`:

| Variable | Description |
| :--- | :--- |
| `$fqdn` | Management Node FQDN (e.g., pexip.example.com). |
| `$clientId` | The **Client ID** generated in Step 1. |
| `$privateKeyPath` | Local path to the `.pem` key (e.g., `C:\...\my-oauth.pem`). |
| `$templateId` | The ID of the Sync Template to trigger (usually `5`). |
| `$maxLogSizeMB` | File size limit for log rotation (default: `1`). |

---

## 3. Script Features

* **Secure ES256 Auth:** Uses the Elliptic Curve private key for JWT signing.
* **Anti-Replay Security:** Includes a unique `jti` claim for every request.
* **Full Metrics Reporting:** Reports Created/Updated/Deleted counts for Users, VMRs, and Devices.
* **Rotating Logs:** Local audit trail (`pexip_sync.log`) that auto-rotates at 1MB.

---

## 4. Usage

Run the script manually via PowerShell 7:

```powershell
.\triggerLDAPsync.ps1

---

## Scheduling Automation
To automate the sync (e.g., every 4 hours), create a Windows Scheduled Task:

Program: pwsh.exe

Arguments: -ExecutionPolicy Bypass -File "C:\Path\To\triggerLDAPsync.ps1"