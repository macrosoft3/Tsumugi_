insert into users (id, email, password_hash)
values
    ('00000000-0000-0000-0000-000000000001', 'masuda@example.jp', 'development-only'),
    ('00000000-0000-0000-0000-000000000002', 'hana@example.jp', 'development-only')
on conflict (id) do nothing;

insert into profiles (user_id, display_name, tsumugi_id, bio, visibility)
values
    ('00000000-0000-0000-0000-000000000001', 'Masuda', 'masuda', '家族、友人、仕事仲間との連絡を安心して続けるための場所。', 'friends_only'),
    ('00000000-0000-0000-0000-000000000002', '佐藤 花', 'hana_sato', '週末の連絡を静かにまとめます。', 'friends_only')
on conflict (user_id) do nothing;
