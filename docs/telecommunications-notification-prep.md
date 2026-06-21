# Telecommunications Business Notification Preparation

> This is an operational filing-preparation document, not legal advice.
> Do not submit a regulatory filing from an automated agent without representative approval and final professional review.


## Current Filing Position

Tsumugi is planned as a messaging and social communication service. Because it will mediate communications between users, it should be treated as potentially subject to Japan's Telecommunications Business Act before public beta or production launch.

The likely path is a telecommunications business notification rather than registration, assuming Tsumugi does not install large-scale telecommunications line facilities itself and instead uses ordinary cloud/hosting/network providers. This must be confirmed before launch.

## Decision Gate

Do not launch a public beta, production service, or invite real users until one of the following is recorded:

- A qualified professional confirms notification/registration is not required, with reasons.
- A telecommunications business notification has been submitted and accepted or otherwise handled by the competent authority.
- The product scope is changed so it no longer mediates communications between users.

## Information Needed For Filing

Fill the following before submission:

| Item | Draft / Status |
| --- | --- |
| Legal operator | Ether LLC / confirm exact registered Japanese name |
| Operator address | Confirm current registered office from corporate records |
| Representative | Confirm current representative name |
| Contact email | Confirm legal/support mailbox |
| Service name | Tsumugi |
| Service category | SNS / messaging application |
| Service description | User accounts, profiles, friend relationships, one-to-one chat, group chat, push notifications, block/report/account deletion |
| Business area | Japan first; confirm whether overseas users are allowed |
| Planned launch date | TBD; must be after filing decision |
| Telecommunications facilities | Cloud application servers, databases, push notification integration, internet connectivity via third-party providers; no own large-scale telecom line facilities assumed |
| User data handled | Account data, profile data, messages, attachments if added, friend graph, group membership, push tokens, IP/security logs |
| Outsourcing / hosting | TBD; decide before filing and privacy policy |
| Terms of Use | Required before production |
| Privacy Policy | Required before production |
| Communications secrecy policy | Required before production |
| Abuse/legal request process | Required before production |

## Attachments To Prepare

- Service overview.
- System architecture and data-flow diagram.
- Hosting and outsourcing list.
- Data classification and retention table.
- Communications secrecy policy.
- Privacy Policy.
- Terms of Use.
- Abuse report, takedown, and legal request workflow.
- Incident response workflow.
- External transmission inventory.

## Filing Workflow

1. Freeze the MVP scope used for the filing decision.
2. Confirm whether the service is registration, notification, exempt, or out of scope.
3. Confirm competent authority and latest form with the Ministry of Internal Affairs and Communications or a qualified professional.
4. Fill operator, service, business area, facilities, launch date, and contact details.
5. Obtain representative approval.
6. Submit through the official channel.
7. Store submission receipt, submitted form, and authority correspondence in a private compliance folder.
8. Add the filing status to the release checklist.

## Product Changes That Require Re-Review

- Public timelines, channels, open groups, search-indexed profiles, or public posts.
- Voice/video calls.
- File attachments or media storage.
- E2EE rollout.
- Overseas users or overseas hosting.
- Advertising, analytics SDKs, or third-party tracking.
- Official accounts, payments, marketplace, or bot platform.

## Immediate Tasks

- [ ] Choose backend/hosting provider and region.
- [ ] Draft Terms of Use.
- [ ] Draft Privacy Policy.
- [ ] Draft communications secrecy policy.
- [ ] Draft data-flow diagram.
- [ ] Decide support/legal request contact.
- [ ] Confirm filing route with professional or authority.
- [ ] Record representative approval before submission.
