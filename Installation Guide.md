# Install Desktop Widgets on Your Mac

## Install or update from the signed download

Requires macOS 14 or later. Use the disk image that contains **Install Desktop Widgets** (build 22 or later). If you see only an app and an Applications arrow, get the newer download.

1. Leave your widgets where they are. If you built the old app in Xcode, take a screenshot of your layout and note your Weather city before switching.
2. Open the downloaded DMG and double-click **Install Desktop Widgets**. Confirm the normal macOS prompt and choose **Install** or **Update**.
3. If setup detects a different app identity, it explains what may change. Allow access to the old app’s data if you want to bring over appearance settings. You can cancel or continue without importing if those settings are unavailable.
4. Once Desktop Widgets opens, eject **Desktop Widgets** from Finder’s sidebar. Check **Appearance**, your widgets and your Weather city. Calendar access is optional.
5. For a first installation or missing widgets, Control-click the desktop, choose **Edit Widgets** and search for **Desktop Widgets**. Give existing widgets time to refresh before removing any.

No Xcode, developer sign-in, scheduled rebuild or weekly renewal is needed. For a manual update, run the installer from the newer download. If macOS cannot verify the download, request a fresh signed copy and leave security checks enabled.

## Switching from the source installer

Setup checks both Applications folders, quits the old app normally, archives it and turns off its automatic refresh. No Terminal command is needed. It installs in the same location, or in your home Applications folder for a first install. Stop using the old Install, Refresh and Enable Automatic Refresh commands.

Matching identities let the app reuse the existing shared settings. If a different Apple account built the original, the installer can transfer the theme, text coverage and widget font overrides when readable. Existing choices in the new app take priority. macOS manages widget placement and editing options separately. You may need to add widgets again, edit them and grant Calendar access.

If setup reports a refresh in progress, wait for it to finish and run setup again. If there are two copies, archive the extra copy outside Applications before retrying. A failed replacement may leave the old schedule off. The previous app ZIP is in `~/Library/Application Support/Desktop Widgets/Backups` (Finder → Go → Go to Folder). Keep it closed unless restoring. To restore, quit the new app, move it out of Applications and extract the backup into the original location. Old development builds may require renewed signing. The ZIP backs up the app only. Leave its original settings containers in place.

## Personal Team source installation

The following sections apply only to building the separate development version from source.

You do not need to know how to code. The setup command handles the build, installation, and widget refresh for you.

## First time

1. Install **Xcode** from the Mac App Store. It is large, but the Apple tools inside it are required for the free personal build.
2. Open Xcode once and let its setup finish.
3. In Xcode, choose **Xcode → Settings → Accounts**, press **+**, and sign in with your Apple Account. Xcode handles the sign-in; Desktop Widgets never asks for or sees your password.
4. Quit Xcode. In this folder, double-click **Install Desktop Widgets.command**.
5. When asked about automatic maintenance, press Return to choose **Yes**. This is the recommended choice.
6. When the app opens, Control-click the desktop, choose **Edit Widgets**, search for **Desktop Widgets**, and drag the widgets you want into place.
7. Use the short **Make it yours** checklist below.

Apple requires you to place widgets yourself. Desktop Widgets cannot automatically arrange your desktop.

## Make it yours

- Open **Appearance** in the Desktop Widgets app to choose one coordinated style for every widget.
- Control-click a placed Weather widget, choose **Edit Widget**, and select your city and preferred details.
- Calendar access is optional. Enable it from **Home** or **Calendar** in the app only if you want private event dots, counts, or next-event timing.

Each placed widget keeps its own choices, so you can add multiple sizes or configurations without changing the others.

## Automatic maintenance

Apple says free Personal Team profiles expire after 7 days when Xcode uses one. Xcode 26.6 can legitimately produce a profile-free macOS build for Desktop Widgets because its App Group, sandbox, network, and Calendar permissions are unrestricted macOS entitlements. Automatic maintenance handles either signing form:

- A tiny check runs when you log in and once a day at 11:00 AM, then exits. It does not stay running.
- Most days it only reads the profile expiration or local signing timestamp and does not open Xcode or rebuild anything.
- During the final 48 hours—normally around day 5—it refreshes Desktop Widgets at low priority. Profile-free builds use the same conservative seven-day window rather than assuming they never need maintenance.
- If the Mac is asleep at 11:00 AM, macOS runs the missed check after it wakes.
- Success is quiet. A notification appears only when you need to open Xcode or use the manual refresh.

The automatic refresh normally keeps working without attention while the Mac has internet access, Xcode remains signed in, and the signing certificate is available. Those are usually stable after first setup, but Apple can occasionally require a new sign-in or two-factor confirmation. The helper cannot and will not automate Apple credentials.

Double-click **Enable Automatic Refresh.command** to turn maintenance on later, or **Disable Automatic Refresh.command** to turn it off. Both are safe to run repeatedly.

## Manual fallback

If a notification says Desktop Widgets needs attention, first open Xcode and complete any sign-in or setup message. Then double-click **Refresh Desktop Widgets.command**. It rebuilds the same app with the same local identifiers, installs it in `~/Applications`, and refreshes only Desktop Widgets. Automatic maintenance retries at the next daily check after a failure.

Keep the installer copy saved under **Library → Application Support → Desktop Widgets → Installer**. The app’s Help page can show the refresh command in Finder.

## If setup stops

- **Xcode is missing:** install it from the Mac App Store and open it once.
- **No Personal Team:** add your Apple Account in Xcode Settings → Accounts, then run Install again.
- **Signing or provisioning failed:** open `DesktopWidgets.xcodeproj` once in Xcode and choose your **Personal Team** for both DesktopWidgets targets if Xcode asks. Then quit Xcode and run Refresh.
- **App Group unavailable:** stop. The app and widget need that capability to share appearance settings, so the installer will not remove it or install a reduced build.
- **Command blocked by macOS:** Control-click the command, choose **Open**, then confirm once.

The installation log is at `~/Library/Logs/Desktop Widgets/installation.log`; automatic-maintenance details are at `~/Library/Logs/Desktop Widgets/automatic-refresh.log`. Logs are size-limited, and Apple Account addresses and credential-like values are redacted. The installer never requests, prints, or stores an Apple password or authentication token.
