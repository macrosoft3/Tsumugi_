begin;

create extension if not exists pgcrypto;

create table if not exists users (
    id uuid primary key default gen_random_uuid(),
    email text not null unique,
    password_hash text not null,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    deleted_at timestamptz
);

create table if not exists profiles (
    user_id uuid primary key references users(id) on delete cascade,
    display_name text not null,
    tsumugi_id text not null unique,
    bio text not null default '',
    visibility text not null default 'friends_only',
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint profiles_visibility_check check (visibility in ('public', 'friends_only', 'private'))
);

create table if not exists sessions (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references users(id) on delete cascade,
    token_hash text not null unique,
    expires_at timestamptz not null,
    created_at timestamptz not null default now(),
    revoked_at timestamptz
);

create table if not exists friend_requests (
    id uuid primary key default gen_random_uuid(),
    requester_id uuid not null references users(id) on delete cascade,
    recipient_id uuid not null references users(id) on delete cascade,
    status text not null default 'pending',
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint friend_requests_status_check check (status in ('pending', 'accepted', 'rejected', 'cancelled')),
    constraint friend_requests_not_self check (requester_id <> recipient_id),
    unique (requester_id, recipient_id)
);

create table if not exists friendships (
    user_id uuid not null references users(id) on delete cascade,
    friend_id uuid not null references users(id) on delete cascade,
    created_at timestamptz not null default now(),
    primary key (user_id, friend_id),
    constraint friendships_not_self check (user_id <> friend_id)
);

create table if not exists blocks (
    blocker_id uuid not null references users(id) on delete cascade,
    blocked_id uuid not null references users(id) on delete cascade,
    reason text,
    created_at timestamptz not null default now(),
    primary key (blocker_id, blocked_id),
    constraint blocks_not_self check (blocker_id <> blocked_id)
);

create table if not exists conversations (
    id uuid primary key default gen_random_uuid(),
    kind text not null,
    title text,
    direct_key text,
    created_by uuid not null references users(id) on delete restrict,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint conversations_kind_check check (kind in ('direct', 'group'))
);

alter table conversations add column if not exists direct_key text;

create table if not exists conversation_members (
    conversation_id uuid not null references conversations(id) on delete cascade,
    user_id uuid not null references users(id) on delete cascade,
    role text not null default 'member',
    joined_at timestamptz not null default now(),
    last_read_message_id uuid,
    muted_until timestamptz,
    left_at timestamptz,
    primary key (conversation_id, user_id)
);

create table if not exists messages (
    id uuid primary key default gen_random_uuid(),
    conversation_id uuid not null references conversations(id) on delete cascade,
    sender_id uuid not null references users(id) on delete restrict,
    body text not null,
    created_at timestamptz not null default now(),
    deleted_at timestamptz,
    constraint messages_body_length check (char_length(body) between 1 and 4000)
);

create table if not exists message_receipts (
    message_id uuid not null references messages(id) on delete cascade,
    user_id uuid not null references users(id) on delete cascade,
    read_at timestamptz not null default now(),
    primary key (message_id, user_id)
);

create table if not exists devices (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references users(id) on delete cascade,
    platform text not null default 'ios',
    apns_token_hash text not null,
    apns_token_ciphertext text not null,
    environment text not null default 'sandbox',
    last_seen_at timestamptz not null default now(),
    disabled_at timestamptz,
    unique (user_id, apns_token_hash)
);

create table if not exists notification_settings (
    user_id uuid primary key references users(id) on delete cascade,
    messages_enabled boolean not null default true,
    friend_requests_enabled boolean not null default true,
    group_invites_enabled boolean not null default true,
    show_message_preview boolean not null default false,
    updated_at timestamptz not null default now()
);

create table if not exists public_posts (
    id uuid primary key default gen_random_uuid(),
    author_id uuid not null references users(id) on delete cascade,
    body text not null,
    created_at timestamptz not null default now(),
    deleted_at timestamptz,
    constraint public_posts_body_length check (char_length(body) between 1 and 280)
);

create table if not exists safety_reports (
    id uuid primary key default gen_random_uuid(),
    reporter_id uuid not null references users(id) on delete cascade,
    target_type text not null,
    target_id uuid not null,
    reason text not null,
    detail text not null default '',
    created_at timestamptz not null default now()
);

create table if not exists audit_logs (
    id uuid primary key default gen_random_uuid(),
    actor_id uuid references users(id) on delete set null,
    action text not null,
    subject_type text not null,
    subject_id uuid,
    metadata jsonb not null default '{}'::jsonb,
    created_at timestamptz not null default now()
);

create index if not exists messages_conversation_created_idx on messages(conversation_id, created_at desc);
create unique index if not exists conversations_direct_key_idx on conversations(direct_key) where direct_key is not null;
create index if not exists public_posts_created_idx on public_posts(created_at desc) where deleted_at is null;
create index if not exists devices_user_active_idx on devices(user_id) where disabled_at is null;
create index if not exists safety_reports_target_idx on safety_reports(target_type, target_id);

commit;
