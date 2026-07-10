# Push Notifications

Push notifications do not point to a Git repository.

For Tsumugi, Push is established by:

1. Bundle ID: `com.masudaso.Tsumugi`.
2. Apple Developer App ID with Push Notifications capability.
3. APNs authentication key or certificate held in managed secrets.
4. iOS device token registration from the installed app.
5. Backend call to APNs for each notification.

APNs private keys, Key IDs, Team IDs used as secrets, and provider credentials must not be committed to Git. Notification payloads should avoid message bodies and use a restrained text such as `新しいメッセージがあります`.
