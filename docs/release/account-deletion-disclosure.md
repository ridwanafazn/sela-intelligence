# Account Deletion Disclosure - Beta Draft

Deleting a SELA account is permanent.

Deleted data includes:

- account and profile,
- journals and drafts,
- conversations and messages,
- memories and their sources,
- insights, feedback, and schedules,
- per-entry journal analyses,
- AI usage metadata linked to the account,
- sessions and authentication tokens,
- the encrypted local journal cache and key on the device.

Data export should be requested before deletion. The export excludes password
hashes, refresh-token hashes, and action-token hashes.

The account is deactivated immediately and a purge job runs asynchronously.
Backups may retain protected copies until their configured retention window
expires.

The app clears local state after a successful deletion request. If the request
fails, local cleanup still happens when the app returns to an unauthenticated
state.

Support contact and the final deletion URL must be added before public release.
