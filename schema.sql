CREATE DATABASE IF NOT EXISTS stream_platform CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE stream_platform;

CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    stream_key VARCHAR(64) NOT NULL UNIQUE,
    display_name VARCHAR(100) DEFAULT '',
    bio TEXT,
    avatar_url VARCHAR(255) DEFAULT '',
    gif_url VARCHAR(500) DEFAULT '',
    halo_id VARCHAR(50) NOT NULL DEFAULT 'basic_color',
    halo_color VARCHAR(20) NOT NULL DEFAULT '#8b5cf6',
    banner_color VARCHAR(180) NOT NULL DEFAULT 'linear-gradient(135deg, #1e1b4b 0%, #312e81 40%, #0f172a 100%)',
    banner_url VARCHAR(255) NOT NULL DEFAULT '',
    banner_border_id VARCHAR(50) NOT NULL DEFAULT 'none',
    banner_border_color VARCHAR(20) NOT NULL DEFAULT '#8b5cf6',
    profile_tagline VARCHAR(80) NOT NULL DEFAULT '',
    site_theme VARCHAR(40) NOT NULL DEFAULT 'midnight',
    has_pet_bed TINYINT(1) NOT NULL DEFAULT 0,
    has_beast_cage TINYINT(1) NOT NULL DEFAULT 0,
    pet_bed_tier TINYINT NOT NULL DEFAULT 0,
    beast_cage_tier TINYINT NOT NULL DEFAULT 0,
    pet_food INT NOT NULL DEFAULT 5,
    coins INT NOT NULL DEFAULT 100,
    diamonds INT NOT NULL DEFAULT 0,
    vip_tier ENUM('none', 'silver', 'gold', 'platinum') NOT NULL DEFAULT 'none',
    vip_expires_at TIMESTAMP NULL DEFAULT NULL,
    checkin_streak INT NOT NULL DEFAULT 0,
    last_checkin_date DATE NULL DEFAULT NULL,
    referral_code VARCHAR(16) NULL UNIQUE,
    referred_by_user_id INT NULL,
    alert_token VARCHAR(64) NULL UNIQUE,
    email_verified TINYINT(1) NOT NULL DEFAULT 0,
    email_verified_at TIMESTAMP NULL DEFAULT NULL,
    two_factor_enabled TINYINT(1) NOT NULL DEFAULT 0,
    two_factor_secret VARCHAR(64) NULL,
    two_factor_backup_codes_json JSON NULL,
    xp INT NOT NULL DEFAULT 0,
    is_admin TINYINT(1) NOT NULL DEFAULT 0,
    is_banned TINYINT(1) NOT NULL DEFAULT 0,
    ban_reason VARCHAR(255) DEFAULT '',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_stream_key (stream_key),
    INDEX idx_users_xp (xp)
);

CREATE TABLE IF NOT EXISTS streams (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    stream_session_id VARCHAR(64) DEFAULT '',
    title VARCHAR(200) NOT NULL DEFAULT 'Live Stream',
    category VARCHAR(50) NOT NULL DEFAULT 'General',
    is_live BOOLEAN NOT NULL DEFAULT FALSE,
    viewer_count INT NOT NULL DEFAULT 0,
    peak_viewers INT NOT NULL DEFAULT 0,
    total_views INT NOT NULL DEFAULT 0,
    likes INT NOT NULL DEFAULT 0,
    is_cookout BOOLEAN NOT NULL DEFAULT FALSE,
    is_mature TINYINT(1) NOT NULL DEFAULT 0,
    allow_clips TINYINT(1) NOT NULL DEFAULT 1,
    is_door_locked TINYINT(1) NOT NULL DEFAULT 0,
    family_id INT NULL,
    thumbnail_url VARCHAR(255) DEFAULT '',
    thumbnail_updated_at TIMESTAMP NULL DEFAULT NULL,
    started_at TIMESTAMP NULL DEFAULT NULL,
    ended_at TIMESTAMP NULL DEFAULT NULL,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_is_live (is_live),
    INDEX idx_session (stream_session_id),
    INDEX idx_cookout (is_cookout)
);

CREATE TABLE IF NOT EXISTS chat_messages (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NULL,
    username VARCHAR(50) NOT NULL,
    channel_username VARCHAR(50) NOT NULL,
    message TEXT NOT NULL,
    is_deleted TINYINT(1) DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_channel (channel_username)
);

CREATE TABLE IF NOT EXISTS families (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(64) NOT NULL UNIQUE,
    tag VARCHAR(4) NOT NULL UNIQUE,
    flag_url VARCHAR(255) NULL,
    owner_id INT NOT NULL,
    description TEXT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_fee_at TIMESTAMP NULL DEFAULT NULL,
    next_fee_at TIMESTAMP NULL DEFAULT NULL,
    fee_status ENUM('paid', 'past_due') NOT NULL DEFAULT 'paid',
    prestige_points INT NOT NULL DEFAULT 0,
    prestige_level INT NOT NULL DEFAULT 0,
    rank_titles_json JSON NULL,
    recommended_tech_id VARCHAR(50) NULL,
    gift_level INT NOT NULL DEFAULT 1,
    gift_level_xp INT NOT NULL DEFAULT 0,
    mega_chest_points INT NOT NULL DEFAULT 0,
    mega_chest_cycle INT NOT NULL DEFAULT 1,
    last_rally_at TIMESTAMP NULL DEFAULT NULL,
    FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_tag (tag)
);

CREATE TABLE IF NOT EXISTS family_fee_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    family_id INT NOT NULL,
    amount_total INT NOT NULL DEFAULT 250,
    amount_collected INT NOT NULL DEFAULT 0,
    creator_covered INT NOT NULL DEFAULT 0,
    member_count INT NOT NULL DEFAULT 1,
    status ENUM('paid', 'past_due') NOT NULL DEFAULT 'paid',
    breakdown_json JSON NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    INDEX idx_fam_fee (family_id, created_at)
);

CREATE TABLE IF NOT EXISTS family_members (
    family_id INT NOT NULL,
    user_id INT NOT NULL,
    role ENUM('admin', 'vip', 'mod', 'member') NOT NULL DEFAULT 'member',
    rank_level TINYINT NOT NULL DEFAULT 2,
    officer_title VARCHAR(40) NULL,
    weekly_contribution INT NOT NULL DEFAULT 0,
    total_contribution INT NOT NULL DEFAULT 0,
    last_active_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
    tech_charges INT NOT NULL DEFAULT 10,
    tech_charges_updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
    joined_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (family_id, user_id),
    UNIQUE KEY uq_user_family (user_id),
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_user_role (user_id, role)
);

CREATE TABLE IF NOT EXISTS family_invites_requests (
    id INT AUTO_INCREMENT PRIMARY KEY,
    family_id INT NOT NULL,
    user_id INT NOT NULL,
    status ENUM('pending', 'approved', 'rejected') DEFAULT 'pending',
    requested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_fam_status (family_id, status)
);

CREATE TABLE IF NOT EXISTS family_xp_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    family_id INT NOT NULL,
    xp_amount INT NOT NULL,
    source_type ENUM('stream_hours', 'chat_engagement', 'mini_game', 'paid_boost') NOT NULL,
    description VARCHAR(255) NULL,
    user_id INT NULL,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    INDEX idx_fam_xp (family_id, timestamp)
);

CREATE TABLE IF NOT EXISTS channel_moderations (
    id INT AUTO_INCREMENT PRIMARY KEY,
    channel_username VARCHAR(50) NOT NULL,
    target_username VARCHAR(50) NOT NULL,
    moderator_username VARCHAR(50) NOT NULL,
    action_type ENUM('timeout', 'ban') NOT NULL,
    expires_at TIMESTAMP NULL,
    reason VARCHAR(255) DEFAULT '',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_channel_target (channel_username, target_username)
);

CREATE TABLE IF NOT EXISTS user_follows (
    id INT AUTO_INCREMENT PRIMARY KEY,
    follower_id INT NOT NULL,
    following_id INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_follow (follower_id, following_id),
    FOREIGN KEY (follower_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (following_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS direct_messages (
    id INT AUTO_INCREMENT PRIMARY KEY,
    sender_id INT NOT NULL,
    recipient_id INT NOT NULL,
    message TEXT NOT NULL,
    status ENUM('inbox', 'request', 'accepted', 'declined') NOT NULL DEFAULT 'inbox',
    is_read TINYINT(1) DEFAULT 0,
    read_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (sender_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (recipient_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_dm_status (recipient_id, status)
);

CREATE TABLE IF NOT EXISTS gifts (
    id VARCHAR(50) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    emoji VARCHAR(32) NOT NULL,
    coin_cost INT NOT NULL DEFAULT 10,
    category ENUM('starter', 'popular', 'elite', 'epic') DEFAULT 'starter',
    animation_type VARCHAR(50) DEFAULT 'burst',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS gift_transactions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    gift_id VARCHAR(50) NOT NULL,
    sender_id INT NOT NULL,
    recipient_id INT NOT NULL,
    channel_username VARCHAR(50) NOT NULL,
    coin_amount INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (sender_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (recipient_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_channel_gifts (channel_username, created_at),
    INDEX idx_recipient_gifts (recipient_id, created_at)
);

CREATE TABLE IF NOT EXISTS user_photos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    photo_url VARCHAR(255) NOT NULL,
    caption VARCHAR(255) DEFAULT '',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_user_photos (user_id, created_at)
);

CREATE TABLE IF NOT EXISTS password_reset_tokens (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    token_hash VARCHAR(64) NOT NULL UNIQUE,
    expires_at TIMESTAMP NOT NULL,
    used_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_reset_user_expires (user_id, expires_at)
);

CREATE TABLE IF NOT EXISTS coin_purchases (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    package_id VARCHAR(50) NOT NULL,
    coins_amount INT NOT NULL,
    amount_cents INT NOT NULL,
    currency VARCHAR(10) NOT NULL DEFAULT 'usd',
    stripe_session_id VARCHAR(255) NOT NULL UNIQUE,
    stripe_payment_intent_id VARCHAR(255) NULL,
    payment_method_type VARCHAR(50) NULL,
    status ENUM('pending', 'paid', 'failed', 'expired') NOT NULL DEFAULT 'pending',
    fulfilled_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_coin_purchases_user (user_id, created_at)
);

CREATE TABLE IF NOT EXISTS user_xp_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    xp_amount INT NOT NULL,
    source_type ENUM('send_gift', 'receive_gift', 'watch_stream', 'join_stream', 'chat_comment', 'family_gift_boost', 'start_stream', 'mini_game') NOT NULL,
    description VARCHAR(255) NULL,
    related_user_id INT NULL,
    channel_username VARCHAR(50) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_user_xp_log (user_id, created_at)
);

CREATE TABLE IF NOT EXISTS special_items (
    id VARCHAR(50) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    emoji VARCHAR(32) NOT NULL,
    description VARCHAR(255) NOT NULL,
    target_scope ENUM('user', 'family') NOT NULL DEFAULT 'user',
    buff_type VARCHAR(50) NOT NULL,
    multiplier DECIMAL(4,2) NOT NULL DEFAULT 2.00,
    duration_minutes INT NOT NULL DEFAULT 30,
    is_purchasable TINYINT(1) NOT NULL DEFAULT 0,
    coin_cost INT NOT NULL DEFAULT 0,
    rarity ENUM('common', 'rare', 'epic', 'legendary') NOT NULL DEFAULT 'rare',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS user_inventory (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    item_id VARCHAR(50) NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_user_item (user_id, item_id),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (item_id) REFERENCES special_items(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS active_buffs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    target_type ENUM('user', 'family') NOT NULL,
    target_id INT NOT NULL,
    item_id VARCHAR(50) NOT NULL,
    buff_type VARCHAR(50) NOT NULL,
    multiplier DECIMAL(4,2) NOT NULL DEFAULT 2.00,
    activated_by_user_id INT NULL,
    expires_at TIMESTAMP NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_active_buff_lookup (target_type, target_id, buff_type, expires_at)
);

CREATE TABLE IF NOT EXISTS family_tech_progress (
    family_id INT NOT NULL,
    tech_id VARCHAR(50) NOT NULL,
    level INT NOT NULL DEFAULT 0,
    current_points INT NOT NULL DEFAULT 0,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (family_id, tech_id),
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS family_tech_contributions (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    family_id INT NOT NULL,
    user_id INT NOT NULL,
    tech_id VARCHAR(50) NOT NULL,
    charges_spent INT UNSIGNED NOT NULL,
    points_added INT UNSIGNED NOT NULL,
    is_recommended TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_ftc_family_created (family_id, created_at),
    KEY idx_ftc_user_created (user_id, created_at),
    KEY idx_ftc_tech_created (tech_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS family_chests (
    id INT AUTO_INCREMENT PRIMARY KEY,
    family_id INT NOT NULL,
    source_type VARCHAR(40) NOT NULL DEFAULT 'milestone',
    tier ENUM('common', 'rare', 'epic', 'legendary') NOT NULL DEFAULT 'common',
    title VARCHAR(150) NOT NULL,
    description VARCHAR(255) NULL,
    triggered_by_user_id INT NULL,
    gift_xp_value INT NOT NULL DEFAULT 10,
    mega_points_value INT NOT NULL DEFAULT 10,
    expires_at TIMESTAMP NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    INDEX idx_fam_chests_active (family_id, expires_at)
);

CREATE TABLE IF NOT EXISTS family_chest_claims (
    chest_id INT NOT NULL,
    user_id INT NOT NULL,
    reward_json JSON NULL,
    claimed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (chest_id, user_id),
    FOREIGN KEY (chest_id) REFERENCES family_chests(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS family_mega_chest_claims (
    id INT AUTO_INCREMENT PRIMARY KEY,
    family_id INT NOT NULL,
    cycle_number INT NOT NULL,
    user_id INT NOT NULL,
    reward_json JSON NULL,
    claimed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_mega_claim (family_id, cycle_number, user_id),
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS events (
    id INT AUTO_INCREMENT PRIMARY KEY,
    event_type VARCHAR(50) NOT NULL,
    title VARCHAR(150) NOT NULL,
    description TEXT NULL,
    category ENUM('live_minigame', 'multi_day_activity', 'coop_rally') NOT NULL DEFAULT 'live_minigame',
    status ENUM('upcoming', 'registration', 'live', 'completed', 'cancelled') NOT NULL DEFAULT 'registration',
    registration_opens_at DATETIME NOT NULL,
    starts_at DATETIME NOT NULL,
    ends_at DATETIME NOT NULL,
    min_families INT NOT NULL DEFAULT 2,
    max_families INT NOT NULL DEFAULT 10,
    max_starters INT NOT NULL DEFAULT 5,
    max_subs INT NOT NULL DEFAULT 2,
    scoring_mode ENUM('total', 'top_n', 'fixed_roster') NOT NULL DEFAULT 'fixed_roster',
    config_json JSON NULL,
    state_json JSON NULL,
    results_json JSON NULL,
    created_by_user_id INT NULL,
    notified_open_at TIMESTAMP NULL DEFAULT NULL,
    notified_reminder_at TIMESTAMP NULL DEFAULT NULL,
    notified_live_at TIMESTAMP NULL DEFAULT NULL,
    started_at TIMESTAMP NULL DEFAULT NULL,
    completed_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_events_status_time (status, starts_at)
);

CREATE TABLE IF NOT EXISTS event_registrations (
    id INT AUTO_INCREMENT PRIMARY KEY,
    event_id INT NOT NULL,
    family_id INT NOT NULL,
    registered_by_user_id INT NOT NULL,
    starters_json JSON NOT NULL,
    subs_json JSON NOT NULL,
    team_color VARCHAR(20) NULL,
    status ENUM('registered', 'withdrawn') NOT NULL DEFAULT 'registered',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_event_family (event_id, family_id),
    FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE CASCADE,
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS event_scores (
    event_id INT NOT NULL,
    family_id INT NOT NULL,
    score INT NOT NULL DEFAULT 0,
    placement INT NULL,
    stats_json JSON NULL,
    rewards_json JSON NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (event_id, family_id),
    FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE CASCADE,
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS event_member_scores (
    event_id INT NOT NULL,
    family_id INT NOT NULL,
    user_id INT NOT NULL,
    score INT NOT NULL DEFAULT 0,
    attended TINYINT(1) NOT NULL DEFAULT 0,
    stats_json JSON NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (event_id, user_id),
    FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE CASCADE,
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS user_notifications (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    type VARCHAR(50) NOT NULL DEFAULT 'system',
    title VARCHAR(150) NOT NULL,
    message VARCHAR(500) NOT NULL,
    link_url VARCHAR(255) NULL,
    is_read TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_user_notif_unread (user_id, is_read, created_at)
);

CREATE TABLE IF NOT EXISTS family_chat_messages (
    id INT AUTO_INCREMENT PRIMARY KEY,
    family_id INT NOT NULL,
    channel ENUM('general', 'officers') NOT NULL DEFAULT 'general',
    user_id INT NULL,
    message_type ENUM('text', 'activity') NOT NULL DEFAULT 'text',
    message TEXT NOT NULL,
    activity_kind VARCHAR(40) NULL,
    activity_meta_json JSON NULL,
    reply_to_id INT NULL,
    mentions_json JSON NULL,
    is_pinned TINYINT(1) NOT NULL DEFAULT 0,
    pinned_by_user_id INT NULL,
    pinned_at TIMESTAMP NULL DEFAULT NULL,
    is_deleted TINYINT(1) NOT NULL DEFAULT 0,
    deleted_by_user_id INT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
    FOREIGN KEY (reply_to_id) REFERENCES family_chat_messages(id) ON DELETE SET NULL,
    INDEX idx_fam_chat_channel (family_id, channel, id),
    INDEX idx_fam_chat_pinned (family_id, channel, is_pinned, pinned_at)
);

CREATE TABLE IF NOT EXISTS family_chat_reactions (
    message_id INT NOT NULL,
    user_id INT NOT NULL,
    emoji VARCHAR(16) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (message_id, user_id, emoji),
    FOREIGN KEY (message_id) REFERENCES family_chat_messages(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_fam_react_msg (message_id)
);

CREATE TABLE IF NOT EXISTS family_chat_reads (
    family_id INT NOT NULL,
    user_id INT NOT NULL,
    channel ENUM('general', 'officers') NOT NULL DEFAULT 'general',
    last_read_message_id INT NOT NULL DEFAULT 0,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (family_id, user_id, channel),
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS family_chat_mutes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    family_id INT NOT NULL,
    user_id INT NOT NULL,
    muted_by_user_id INT NULL,
    reason VARCHAR(255) DEFAULT '',
    expires_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_fam_mute (family_id, user_id),
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_fam_mute_exp (family_id, expires_at)
);

CREATE TABLE IF NOT EXISTS world_chat_messages (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NULL,
    message_type ENUM('text', 'shoutout', 'recruit') NOT NULL DEFAULT 'text',
    message TEXT NOT NULL,
    family_id INT NULL,
    meta_kind VARCHAR(40) NULL,
    meta_json JSON NULL,
    reply_to_id INT NULL,
    mentions_json JSON NULL,
    is_pinned TINYINT(1) NOT NULL DEFAULT 0,
    pinned_by_user_id INT NULL,
    pinned_at TIMESTAMP NULL DEFAULT NULL,
    is_deleted TINYINT(1) NOT NULL DEFAULT 0,
    deleted_by_user_id INT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE SET NULL,
    FOREIGN KEY (reply_to_id) REFERENCES world_chat_messages(id) ON DELETE SET NULL,
    INDEX idx_world_chat_id (is_deleted, id),
    INDEX idx_world_chat_pinned (is_pinned, pinned_at),
    INDEX idx_world_chat_recruit (family_id, message_type, created_at)
);

CREATE TABLE IF NOT EXISTS world_chat_reactions (
    message_id INT NOT NULL,
    user_id INT NOT NULL,
    emoji VARCHAR(16) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (message_id, user_id, emoji),
    FOREIGN KEY (message_id) REFERENCES world_chat_messages(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_world_react_msg (message_id)
);

CREATE TABLE IF NOT EXISTS world_chat_mutes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    muted_by_user_id INT NULL,
    reason VARCHAR(255) DEFAULT '',
    expires_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_world_mute (user_id),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_world_mute_exp (expires_at)
);

CREATE TABLE IF NOT EXISTS family_invitations (
    id INT AUTO_INCREMENT PRIMARY KEY,
    family_id INT NOT NULL,
    inviter_user_id INT NOT NULL,
    invitee_user_id INT NOT NULL,
    status ENUM('pending', 'accepted', 'declined') NOT NULL DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    responded_at TIMESTAMP NULL DEFAULT NULL,
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    FOREIGN KEY (inviter_user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (invitee_user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_fam_inv_invitee (invitee_user_id, status),
    INDEX idx_fam_inv_pair (family_id, invitee_user_id, status)
);

CREATE TABLE IF NOT EXISTS user_profile_unlocks (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    unlock_key VARCHAR(64) NOT NULL,
    source ENUM('level', 'purchase', 'admin') NOT NULL DEFAULT 'purchase',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    UNIQUE KEY uq_user_profile_unlock (user_id, unlock_key),
    INDEX idx_user_unlocks_uid (user_id)
);

CREATE TABLE IF NOT EXISTS user_companions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    kind ENUM('pet', 'beast') NOT NULL,
    slot_index TINYINT NOT NULL DEFAULT 1,
    species_id VARCHAR(50) NOT NULL,
    nickname VARCHAR(40) NOT NULL,
    meter_value DECIMAL(6,2) NOT NULL DEFAULT 30.00,
    meter_updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    total_feeds INT NOT NULL DEFAULT 0,
    total_boosts_earned INT NOT NULL DEFAULT 0,
    last_fed_at TIMESTAMP NULL DEFAULT NULL,
    last_fed_by_username VARCHAR(50) DEFAULT '',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_user_companion_slot (user_id, kind, slot_index),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_companion_user (user_id)
);

CREATE TABLE IF NOT EXISTS companion_feed_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    companion_id INT NOT NULL,
    owner_user_id INT NOT NULL,
    feeder_user_id INT NOT NULL,
    feeder_username VARCHAR(50) NOT NULL,
    kind ENUM('pet', 'beast') NOT NULL,
    delta INT NOT NULL DEFAULT 25,
    triggered_boost TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (companion_id) REFERENCES user_companions(id) ON DELETE CASCADE,
    FOREIGN KEY (owner_user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (feeder_user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_cfeed_cooldown (companion_id, feeder_user_id, created_at),
    INDEX idx_cfeed_recent (companion_id, created_at)
);

CREATE TABLE IF NOT EXISTS solo_game_sessions (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    session_token VARCHAR(64) NOT NULL UNIQUE,
    user_id INT NOT NULL,
    game_id VARCHAR(40) NOT NULL,
    week_key VARCHAR(16) NOT NULL,
    status ENUM('active', 'completed', 'expired') NOT NULL DEFAULT 'active',
    score INT NOT NULL DEFAULT 0,
    duration_sec INT NOT NULL DEFAULT 0,
    meta_json JSON NULL,
    started_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP NULL DEFAULT NULL,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_sgs_user_game (user_id, game_id, started_at),
    INDEX idx_sgs_week (game_id, week_key, status)
);

CREATE TABLE IF NOT EXISTS solo_game_weekly_scores (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    game_id VARCHAR(40) NOT NULL,
    week_key VARCHAR(16) NOT NULL,
    user_id INT NOT NULL,
    best_score INT NOT NULL DEFAULT 0,
    best_meta_json JSON NULL,
    plays_count INT NOT NULL DEFAULT 1,
    achieved_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_solo_week_user (game_id, week_key, user_id),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_solo_leaderboard (game_id, week_key, best_score, achieved_at),
    INDEX idx_solo_user_weeks (user_id, week_key)
);

CREATE TABLE IF NOT EXISTS solo_game_week_settlements (
    game_id VARCHAR(40) NOT NULL,
    week_key VARCHAR(16) NOT NULL,
    participants_count INT NOT NULL DEFAULT 0,
    winners_count INT NOT NULL DEFAULT 0,
    summary_json JSON NULL,
    settled_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (game_id, week_key)
);

CREATE TABLE IF NOT EXISTS solo_game_weekly_payouts (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    game_id VARCHAR(40) NOT NULL,
    week_key VARCHAR(16) NOT NULL,
    user_id INT NOT NULL,
    rank_position INT NOT NULL,
    best_score INT NOT NULL DEFAULT 0,
    coins_awarded INT NOT NULL DEFAULT 0,
    xp_awarded INT NOT NULL DEFAULT 0,
    pet_food_awarded INT NOT NULL DEFAULT 0,
    items_json JSON NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_solo_payout (game_id, week_key, user_id),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_solo_payout_user (user_id, created_at),
    INDEX idx_solo_payout_week (game_id, week_key, rank_position)
);

CREATE TABLE IF NOT EXISTS solo_game_daily_rewards (
    user_id INT NOT NULL,
    reward_date DATE NOT NULL,
    xp_earned INT NOT NULL DEFAULT 0,
    coins_earned INT NOT NULL DEFAULT 0,
    runs_rewarded INT NOT NULL DEFAULT 0,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, reward_date),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS stream_sessions (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    stream_session_id VARCHAR(64) NOT NULL UNIQUE,
    title VARCHAR(200) NOT NULL DEFAULT 'Live Stream',
    category VARCHAR(50) NOT NULL DEFAULT 'General',
    is_cookout TINYINT(1) NOT NULL DEFAULT 0,
    family_id INT NULL,
    peak_viewers INT NOT NULL DEFAULT 0,
    total_views INT NOT NULL DEFAULT 0,
    total_likes INT NOT NULL DEFAULT 0,
    total_gifts_coins INT NOT NULL DEFAULT 0,
    total_chat_messages INT NOT NULL DEFAULT 0,
    started_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ended_at TIMESTAMP NULL DEFAULT NULL,
    duration_sec INT NOT NULL DEFAULT 0,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_ss_user_started (user_id, started_at),
    INDEX idx_ss_ended (ended_at)
);

CREATE TABLE IF NOT EXISTS user_blocks (
    id INT AUTO_INCREMENT PRIMARY KEY,
    blocker_id INT NOT NULL,
    blocked_id INT NOT NULL,
    reason VARCHAR(255) DEFAULT '',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_user_block (blocker_id, blocked_id),
    FOREIGN KEY (blocker_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (blocked_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_ub_blocked (blocked_id)
);

CREATE TABLE IF NOT EXISTS channel_moderators (
    id INT AUTO_INCREMENT PRIMARY KEY,
    channel_user_id INT NOT NULL,
    moderator_user_id INT NOT NULL,
    appointed_by_user_id INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_channel_mod (channel_user_id, moderator_user_id),
    FOREIGN KEY (channel_user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (moderator_user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (appointed_by_user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_cm_mod (moderator_user_id)
);

CREATE TABLE IF NOT EXISTS channel_chat_settings (
    user_id INT PRIMARY KEY,
    slow_mode_seconds INT NOT NULL DEFAULT 0,
    followers_only TINYINT(1) NOT NULL DEFAULT 0,
    block_links TINYINT(1) NOT NULL DEFAULT 0,
    blocked_words_json JSON NULL,
    pinned_message_id BIGINT NULL,
    pinned_message_text VARCHAR(500) NULL,
    pinned_by_username VARCHAR(50) NULL,
    pinned_at TIMESTAMP NULL DEFAULT NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS content_reports (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    reporter_user_id INT NOT NULL,
    target_type ENUM('stream', 'user', 'chat_message', 'dm', 'photo') NOT NULL,
    target_id VARCHAR(100) NULL,
    target_username VARCHAR(50) NULL,
    channel_username VARCHAR(50) NULL,
    reason VARCHAR(100) NOT NULL,
    details VARCHAR(1000) DEFAULT '',
    snapshot_json JSON NULL,
    status ENUM('open', 'reviewing', 'resolved', 'dismissed') NOT NULL DEFAULT 'open',
    reviewed_by_admin_id INT NULL,
    resolution_action VARCHAR(64) NULL,
    resolution_note VARCHAR(500) DEFAULT '',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    resolved_at TIMESTAMP NULL DEFAULT NULL,
    FOREIGN KEY (reporter_user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (reviewed_by_admin_id) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_reports_status_created (status, created_at),
    INDEX idx_reports_target_user (target_username, created_at)
);

CREATE TABLE IF NOT EXISTS admin_audit_log (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    admin_user_id INT NOT NULL,
    admin_username VARCHAR(50) NOT NULL,
    action VARCHAR(80) NOT NULL,
    target_type VARCHAR(40) NOT NULL DEFAULT '',
    target_id VARCHAR(100) NOT NULL DEFAULT '',
    summary VARCHAR(255) DEFAULT '',
    meta_json JSON NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (admin_user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_audit_created (created_at),
    INDEX idx_audit_action (action, created_at)
);

CREATE TABLE IF NOT EXISTS pk_battles (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    challenger_user_id INT NOT NULL,
    opponent_user_id INT NOT NULL,
    challenger_username VARCHAR(50) NOT NULL,
    opponent_username VARCHAR(50) NOT NULL,
    duration_sec INT NOT NULL DEFAULT 180,
    status ENUM('pending', 'active', 'completed', 'declined', 'cancelled') NOT NULL DEFAULT 'pending',
    challenger_score INT NOT NULL DEFAULT 0,
    opponent_score INT NOT NULL DEFAULT 0,
    winner_user_id INT NULL,
    started_at TIMESTAMP NULL DEFAULT NULL,
    ends_at TIMESTAMP NULL DEFAULT NULL,
    ended_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (challenger_user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (opponent_user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_pk_status_ends (status, ends_at),
    INDEX idx_pk_users (challenger_user_id, opponent_user_id, status)
);

CREATE TABLE IF NOT EXISTS stream_polls (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    channel_user_id INT NOT NULL,
    channel_username VARCHAR(50) NOT NULL,
    question VARCHAR(200) NOT NULL,
    options_json JSON NOT NULL,
    status ENUM('active', 'ended') NOT NULL DEFAULT 'active',
    ends_at TIMESTAMP NULL DEFAULT NULL,
    ended_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (channel_user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_polls_channel_status (channel_username, status, created_at)
);

CREATE TABLE IF NOT EXISTS stream_poll_votes (
    poll_id BIGINT NOT NULL,
    user_id INT NOT NULL,
    option_index TINYINT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (poll_id, user_id),
    FOREIGN KEY (poll_id) REFERENCES stream_polls(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS stream_goals (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    channel_user_id INT NOT NULL,
    channel_username VARCHAR(50) NOT NULL,
    title VARCHAR(150) NOT NULL,
    goal_type ENUM('coins', 'likes', 'followers') NOT NULL DEFAULT 'coins',
    target_amount INT NOT NULL DEFAULT 500,
    current_amount INT NOT NULL DEFAULT 0,
    status ENUM('active', 'completed', 'cancelled') NOT NULL DEFAULT 'active',
    completed_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (channel_user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_goals_channel_status (channel_username, status, created_at)
);

CREATE TABLE IF NOT EXISTS diamond_ledger (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    delta INT NOT NULL,
    balance_after INT NOT NULL DEFAULT 0,
    tx_type ENUM('gift_earned', 'convert_to_coins', 'vip_purchase', 'admin_adjust') NOT NULL,
    description VARCHAR(255) DEFAULT '',
    meta_json JSON NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_dl_user_created (user_id, created_at)
);

CREATE TABLE IF NOT EXISTS referral_rewards (
    id INT AUTO_INCREMENT PRIMARY KEY,
    referrer_user_id INT NOT NULL,
    referred_user_id INT NOT NULL UNIQUE,
    coins_awarded INT NOT NULL DEFAULT 100,
    xp_awarded INT NOT NULL DEFAULT 50,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (referrer_user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (referred_user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_ref_referrer (referrer_user_id, created_at)
);

CREATE TABLE IF NOT EXISTS email_verification_tokens (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    code_hash VARCHAR(64) NOT NULL,
    token_hash VARCHAR(64) NOT NULL UNIQUE,
    expires_at TIMESTAMP NOT NULL,
    used_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_evt_user_exp (user_id, expires_at)
);

CREATE TABLE IF NOT EXISTS push_subscriptions (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    endpoint VARCHAR(500) NOT NULL,
    p256dh VARCHAR(255) NOT NULL,
    auth VARCHAR(255) NOT NULL,
    user_agent VARCHAR(255) DEFAULT '',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_push_user_endpoint (user_id, endpoint(255)),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS stream_clips (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    creator_user_id INT NOT NULL,
    channel_username VARCHAR(50) NOT NULL,
    title VARCHAR(180) NOT NULL,
    clip_type ENUM('clip', 'vod') NOT NULL DEFAULT 'clip',
    duration_sec INT NOT NULL DEFAULT 0,
    video_url VARCHAR(500) NOT NULL,
    thumbnail_url VARCHAR(500) DEFAULT '',
    storage_provider ENUM('r2', 's3', 'local') NOT NULL DEFAULT 'local',
    views INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (creator_user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_clips_channel_created (channel_username, created_at),
    INDEX idx_clips_type_created (clip_type, created_at)
);

-- ==========================================
-- Family Stream Rallies (Synchronized Squad Entry)
-- ==========================================
CREATE TABLE IF NOT EXISTS family_stream_rallies (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    family_id INT NOT NULL,
    caller_user_id INT NOT NULL,
    target_user_id INT NOT NULL,
    target_username VARCHAR(50) NOT NULL,
    target_display_name VARCHAR(80) NOT NULL DEFAULT '',
    target_title VARCHAR(200) NOT NULL DEFAULT 'Live Stream',
    target_avatar_url VARCHAR(500) NULL,
    note VARCHAR(200) NOT NULL DEFAULT '',
    duration_seconds INT NOT NULL DEFAULT 120,
    status ENUM('active', 'launched', 'cancelled', 'expired') NOT NULL DEFAULT 'active',
    starts_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    launches_at TIMESTAMP NOT NULL,
    launched_at TIMESTAMP NULL DEFAULT NULL,
    participant_count INT NOT NULL DEFAULT 1,
    max_participants INT NOT NULL DEFAULT 2,
    vip_bonus_slots INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    FOREIGN KEY (caller_user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (target_user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_fsr_family_status (family_id, status, launches_at),
    INDEX idx_fsr_status_launches (status, launches_at)
);

CREATE TABLE IF NOT EXISTS family_stream_rally_participants (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    rally_id BIGINT NOT NULL,
    user_id INT NOT NULL,
    joined_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_fsrp_rally_user (rally_id, user_id),
    FOREIGN KEY (rally_id) REFERENCES family_stream_rallies(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_fsrp_user (user_id)
);

-- ==========================================
-- Stories & Story Highlights (Instagram-style)
-- ==========================================

CREATE TABLE IF NOT EXISTS stories (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    media_type ENUM('image', 'video', 'text') NOT NULL DEFAULT 'image',
    media_url VARCHAR(512) NULL,
    thumbnail_url VARCHAR(512) NULL,
    bg_gradient VARCHAR(255) NULL,
    filter_css VARCHAR(100) NULL,
    caption VARCHAR(500) NULL,
    music_label VARCHAR(160) NULL,
    overlays_json JSON NULL,
    audience ENUM('public', 'followers', 'family') NOT NULL DEFAULT 'public',
    duration_sec INT NOT NULL DEFAULT 6,
    views_count INT NOT NULL DEFAULT 0,
    reactions_count INT NOT NULL DEFAULT 0,
    is_archived TINYINT(1) NOT NULL DEFAULT 0,
    expires_at TIMESTAMP NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_stories_active (expires_at, is_archived, created_at),
    INDEX idx_stories_user (user_id, created_at)
);

CREATE TABLE IF NOT EXISTS story_views (
    id INT AUTO_INCREMENT PRIMARY KEY,
    story_id INT NOT NULL,
    viewer_id INT NOT NULL,
    reaction VARCHAR(32) NULL,
    viewed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (story_id) REFERENCES stories(id) ON DELETE CASCADE,
    FOREIGN KEY (viewer_id) REFERENCES users(id) ON DELETE CASCADE,
    UNIQUE KEY uniq_story_viewer (story_id, viewer_id),
    INDEX idx_story_views_story (story_id, viewed_at)
);

CREATE TABLE IF NOT EXISTS story_sticker_responses (
    id INT AUTO_INCREMENT PRIMARY KEY,
    story_id INT NOT NULL,
    sticker_id VARCHAR(64) NOT NULL,
    sticker_type ENUM('poll', 'question', 'slider') NOT NULL,
    user_id INT NOT NULL,
    option_index INT NULL,
    slider_value INT NULL,
    response_text VARCHAR(500) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (story_id) REFERENCES stories(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    UNIQUE KEY uniq_story_sticker_user (story_id, sticker_id, user_id),
    INDEX idx_ssr_story_sticker (story_id, sticker_id)
);

CREATE TABLE IF NOT EXISTS story_highlights (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    title VARCHAR(60) NOT NULL,
    cover_url VARCHAR(512) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_highlights_user (user_id, created_at)
);

CREATE TABLE IF NOT EXISTS story_highlight_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    highlight_id INT NOT NULL,
    story_id INT NOT NULL,
    sort_order INT NOT NULL DEFAULT 0,
    added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (highlight_id) REFERENCES story_highlights(id) ON DELETE CASCADE,
    FOREIGN KEY (story_id) REFERENCES stories(id) ON DELETE CASCADE,
    UNIQUE KEY uniq_highlight_story (highlight_id, story_id)
);

CREATE TABLE IF NOT EXISTS platform_settings (
    setting_key VARCHAR(64) PRIMARY KEY,
    setting_value VARCHAR(255) NOT NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS featured_streamers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL UNIQUE,
    sort_order INT NOT NULL DEFAULT 0,
    expires_at TIMESTAMP NULL DEFAULT NULL,
    featured_by_user_id INT NULL,
    note VARCHAR(160) DEFAULT '',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_featured_order (sort_order, expires_at),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS featured_exclusions (
    user_id INT PRIMARY KEY,
    excluded_by_user_id INT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ==========================================
-- FORASTREAM MOMENTS: LIKES
-- ==========================================

CREATE TABLE IF NOT EXISTS user_photo_likes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    photo_id INT NOT NULL,
    user_id INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (photo_id) REFERENCES user_photos(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    UNIQUE KEY unique_photo_like (photo_id, user_id),
    INDEX idx_photo_likes_photo (photo_id),
    INDEX idx_photo_likes_user (user_id)
);

-- ==========================================
-- FORASTREAM MOMENTS: COMMENTS
-- ==========================================

CREATE TABLE IF NOT EXISTS user_photo_comments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    photo_id INT NOT NULL,
    user_id INT NOT NULL,
    comment TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (photo_id) REFERENCES user_photos(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_photo_comments_photo (photo_id, created_at),
    INDEX idx_photo_comments_user (user_id)
);

-- ==========================================
-- SITE-WIDE ANALYTICS
-- ==========================================

CREATE TABLE IF NOT EXISTS analytics_events (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    event_type VARCHAR(32) NOT NULL DEFAULT 'pageview',
    visitor_id VARCHAR(64) NOT NULL,
    session_id VARCHAR(64) NOT NULL,
    user_id INT NULL,
    path VARCHAR(255) NOT NULL,
    page_group VARCHAR(48) NOT NULL DEFAULT 'other',
    referrer_url VARCHAR(512) NULL,
    referrer_domain VARCHAR(160) NOT NULL DEFAULT 'direct',
    traffic_source VARCHAR(32) NOT NULL DEFAULT 'direct',
    utm_source VARCHAR(100) NULL,
    utm_medium VARCHAR(100) NULL,
    utm_campaign VARCHAR(120) NULL,
    device_type ENUM('desktop', 'mobile', 'tablet', 'bot', 'app', 'unknown') NOT NULL DEFAULT 'unknown',
    os_name VARCHAR(48) NOT NULL DEFAULT 'Unknown',
    browser_name VARCHAR(48) NOT NULL DEFAULT 'Unknown',
    screen_resolution VARCHAR(24) NULL,
    language VARCHAR(16) NULL,
    country_code VARCHAR(8) NULL,
    timezone VARCHAR(64) NULL,
    is_bot TINYINT(1) NOT NULL DEFAULT 0,
    is_new_visitor TINYINT(1) NOT NULL DEFAULT 0,
    duration_sec INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_ae_created (created_at, is_bot),
    INDEX idx_ae_visitor_created (visitor_id, created_at),
    INDEX idx_ae_session (session_id, created_at),
    INDEX idx_ae_user_created (user_id, created_at),
    INDEX idx_ae_path (path(128), created_at),
    INDEX idx_ae_source (traffic_source, created_at),
    INDEX idx_ae_ref_domain (referrer_domain(100), created_at),
    INDEX idx_ae_device (device_type, created_at)
);

CREATE TABLE IF NOT EXISTS analytics_sessions (
    session_id VARCHAR(64) PRIMARY KEY,
    visitor_id VARCHAR(64) NOT NULL,
    user_id INT NULL,
    is_new_visitor TINYINT(1) NOT NULL DEFAULT 0,
    is_bot TINYINT(1) NOT NULL DEFAULT 0,
    started_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_seen_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    pageviews INT NOT NULL DEFAULT 1,
    duration_sec INT NOT NULL DEFAULT 0,
    entry_path VARCHAR(255) NOT NULL DEFAULT '/',
    exit_path VARCHAR(255) NOT NULL DEFAULT '/',
    referrer_domain VARCHAR(160) NOT NULL DEFAULT 'direct',
    traffic_source VARCHAR(32) NOT NULL DEFAULT 'direct',
    utm_source VARCHAR(100) NULL,
    utm_medium VARCHAR(100) NULL,
    utm_campaign VARCHAR(120) NULL,
    device_type ENUM('desktop', 'mobile', 'tablet', 'bot', 'app', 'unknown') NOT NULL DEFAULT 'unknown',
    os_name VARCHAR(48) NOT NULL DEFAULT 'Unknown',
    browser_name VARCHAR(48) NOT NULL DEFAULT 'Unknown',
    country_code VARCHAR(8) NULL,
    timezone VARCHAR(64) NULL,
    INDEX idx_as_started (started_at, is_bot),
    INDEX idx_as_last_seen (last_seen_at, is_bot),
    INDEX idx_as_visitor (visitor_id, started_at),
    INDEX idx_as_user (user_id, started_at),
    INDEX idx_as_source (traffic_source, started_at)
);

CREATE TABLE IF NOT EXISTS analytics_daily_active_users (
    activity_date DATE NOT NULL,
    user_id INT NOT NULL,
    hits INT NOT NULL DEFAULT 1,
    platform VARCHAR(16) NOT NULL DEFAULT 'web',
    first_seen_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_seen_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (activity_date, user_id),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_adau_user (user_id, activity_date),
    INDEX idx_adau_date_platform (activity_date, platform)
);

CREATE TABLE IF NOT EXISTS mail_campaigns (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    sender_user_id INT NULL,
    sender_name VARCHAR(80) NOT NULL DEFAULT 'StreamPulse HQ',
    category ENUM('system', 'event', 'reward', 'family') NOT NULL DEFAULT 'system',
    target_type ENUM('all', 'user', 'family') NOT NULL DEFAULT 'all',
    target_label VARCHAR(120) NOT NULL DEFAULT 'All Users',
    subject VARCHAR(160) NOT NULL,
    body TEXT NOT NULL,
    action_label VARCHAR(60) NULL,
    action_url VARCHAR(255) NULL,
    rewards_json JSON NULL,
    recipients_count INT NOT NULL DEFAULT 0,
    expires_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (sender_user_id) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_mail_camp_created (created_at)
);

CREATE TABLE IF NOT EXISTS user_mail (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    campaign_id BIGINT NULL,
    user_id INT NOT NULL,
    category ENUM('system', 'event', 'reward', 'family') NOT NULL DEFAULT 'system',
    sender_name VARCHAR(80) NOT NULL DEFAULT 'StreamPulse HQ',
    subject VARCHAR(160) NOT NULL,
    body TEXT NOT NULL,
    action_label VARCHAR(60) NULL,
    action_url VARCHAR(255) NULL,
    rewards_json JSON NULL,
    has_rewards TINYINT(1) NOT NULL DEFAULT 0,
    rewards_claimed TINYINT(1) NOT NULL DEFAULT 0,
    rewards_claimed_at TIMESTAMP NULL DEFAULT NULL,
    is_read TINYINT(1) NOT NULL DEFAULT 0,
    read_at TIMESTAMP NULL DEFAULT NULL,
    is_starred TINYINT(1) NOT NULL DEFAULT 0,
    expires_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (campaign_id) REFERENCES mail_campaigns(id) ON DELETE SET NULL,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_umail_user_created (user_id, created_at),
    INDEX idx_umail_user_attention (user_id, is_read, has_rewards, rewards_claimed),
    INDEX idx_umail_campaign (campaign_id)
);

CREATE TABLE IF NOT EXISTS site_announcements (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(140) NULL,
    message VARCHAR(600) NOT NULL,
    variant ENUM('info', 'promo', 'event', 'warning', 'critical') NOT NULL DEFAULT 'info',
    badge_label VARCHAR(32) NOT NULL DEFAULT 'ANNOUNCEMENT',
    link_label VARCHAR(48) NULL,
    link_url VARCHAR(255) NULL,
    dismissible TINYINT(1) NOT NULL DEFAULT 1,
    priority INT NOT NULL DEFAULT 0,
    status ENUM('active', 'paused', 'cancelled') NOT NULL DEFAULT 'active',
    starts_at DATETIME NOT NULL,
    ends_at DATETIME NULL DEFAULT NULL,
    created_by_user_id INT NULL,
    updated_by_user_id INT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (created_by_user_id) REFERENCES users(id) ON DELETE SET NULL,
    FOREIGN KEY (updated_by_user_id) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_site_ann_window (status, starts_at, ends_at),
    INDEX idx_site_ann_priority (priority, starts_at)
);

CREATE TABLE IF NOT EXISTS developer_feedback (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    category ENUM('bug', 'feature', 'ui_ux', 'performance', 'general') NOT NULL DEFAULT 'general',
    subject VARCHAR(160) NOT NULL,
    message TEXT NOT NULL,
    status ENUM('pending', 'reviewing', 'addressing', 'needs_info', 'fixed', 'wont_fix', 'closed') NOT NULL DEFAULT 'pending',
    priority ENUM('low', 'normal', 'high', 'urgent') NOT NULL DEFAULT 'normal',
    page_url VARCHAR(255) NULL,
    client_meta_json JSON NULL,
    admin_notes TEXT NULL,
    unread_for_admin TINYINT(1) NOT NULL DEFAULT 1,
    unread_for_user TINYINT(1) NOT NULL DEFAULT 0,
    reply_count INT NOT NULL DEFAULT 0,
    last_reply_at TIMESTAMP NULL DEFAULT NULL,
    resolved_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_devfb_status_updated (status, updated_at),
    INDEX idx_devfb_user_updated (user_id, updated_at),
    INDEX idx_devfb_unread_admin (unread_for_admin, status)
);

CREATE TABLE IF NOT EXISTS developer_feedback_replies (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    feedback_id BIGINT NOT NULL,
    sender_type ENUM('user', 'developer', 'system') NOT NULL DEFAULT 'user',
    sender_user_id INT NULL,
    sender_label VARCHAR(80) NOT NULL DEFAULT 'StreamPulse Developer',
    message TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (feedback_id) REFERENCES developer_feedback(id) ON DELETE CASCADE,
    FOREIGN KEY (sender_user_id) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_devfb_replies_fb (feedback_id, created_at)
);

CREATE TABLE IF NOT EXISTS stream_door_admissions (
    channel_user_id INT NOT NULL,
    stream_session_id VARCHAR(64) NOT NULL,
    viewer_user_id INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (channel_user_id, stream_session_id, viewer_user_id),
    FOREIGN KEY (channel_user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (viewer_user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_door_adm_viewer (viewer_user_id)
);
