# Legal Compliance Gate

> This document is an engineering compliance checklist, not legal advice.
> Before public release, paid distribution, user-data collection, or production operation, confirm the final position with a qualified professional.


## Current Risk Level

High. Tsumugi is planned as a social and messaging application with accounts, friend relationships, one-to-one chat, group chat, push notifications, and operational support. That design may fall within Japanese telecommunications-related regulation because it mediates communications between users.

## Pre-Release Gates

- Confirm whether Tsumugi requires telecommunications business notification or registration before any public beta.
- Prepare Terms of Use and Privacy Policy before collecting production user data.
- Define a communications secrecy policy before storing or operating message content.
- Define incident response, deletion requests, abuse reports, legal requests, and sender-information disclosure workflows.
- Maintain an external transmission inventory for analytics, push notification providers, hosting, crash reporting, SDKs, fonts, CDN, and cookies.

## Telecommunications Act Controls

- Treat message content, message metadata, friend relationships, group membership, delivery state, push tokens, IP addresses, and device identifiers as sensitive communication-adjacent data.
- Administrators must not browse, search, export, or inspect message bodies by default.
- Any exceptional access must be limited to consent, user reports, legal requests, security incidents, or service restoration.
- Exceptional access must have a documented reason, approval trail, minimum scope, audit log, and retention limit.
- Automated spam, abuse, or safety systems should avoid message-body inspection where a metadata-based approach is sufficient.

## Personal Information Controls

- Specify purposes for account data, profile data, contacts/friends, messages, notification tokens, logs, and support data.
- Keep retention periods separate for account records, messages, backups, security logs, and audit logs.
- Do not place message bodies, passwords, auth tokens, push tokens, or full verification URLs in application logs.
- Document breach-response criteria, notification paths, and user notice templates.

## Platform / Abuse Operations

- Provide block, report, leave group, account deletion, and support contact flows.
- Keep a takedown and rights-infringement request process ready before adding public profiles, public groups, timelines, channels, or searchable user content.
- Keep law-enforcement and civil disclosure request handling separate from ordinary support.

## Release Checklist

- [ ] Telecommunications classification confirmed.
- [ ] Notification/registration requirement resolved.
- [ ] Terms of Use drafted and reviewed.
- [ ] Privacy Policy drafted and reviewed.
- [ ] Communications secrecy policy reviewed.
- [ ] Data inventory and retention table completed.
- [ ] Admin access policy implemented.
- [ ] Abuse report and block flows implemented.
- [ ] Legal request workflow documented.
- [ ] External transmission list published where required.
