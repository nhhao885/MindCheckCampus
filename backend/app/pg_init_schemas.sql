-- MindCheck Campus — PostgreSQL 16 Dual-Schema Architecture (22 Tables)
CREATE SCHEMA IF NOT EXISTS identity_vault;
CREATE SCHEMA IF NOT EXISTS anon_clinical;
DROP TABLE IF EXISTS identity_vault.emergency_preferences;
SET search_path TO identity_vault, anon_clinical, public;

-- Table: anon_clinical.activity_progress
CREATE TABLE IF NOT EXISTS anon_clinical.activity_progress (
                progress_id TEXT PRIMARY KEY,
                subject_id TEXT NOT NULL,
                activity_id TEXT NOT NULL,
                status TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

-- Table: anon_clinical.approved_memories
CREATE TABLE IF NOT EXISTS anon_clinical.approved_memories (
                memory_id TEXT PRIMARY KEY,
                subject_id TEXT NOT NULL,
                proposal_id TEXT,
                consent_id TEXT NOT NULL,
                text TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

-- Table: identity_vault.audit_events
CREATE TABLE IF NOT EXISTS identity_vault.audit_events (
                event_id TEXT PRIMARY KEY,
                actor TEXT NOT NULL,
                action TEXT NOT NULL,
                target TEXT NOT NULL,
                result TEXT NOT NULL,
                metadata_json TEXT DEFAULT '{}',
                timestamp TEXT NOT NULL
            );

-- Table: identity_vault.auth_sessions
CREATE TABLE IF NOT EXISTS identity_vault.auth_sessions (
                token_hash TEXT PRIMARY KEY,
                principal_id TEXT NOT NULL,
                role TEXT NOT NULL,
                subject_id TEXT DEFAULT '',
                email TEXT DEFAULT '',
                created_at TEXT NOT NULL,
                expires_at TEXT NOT NULL
            );

-- Table: anon_clinical.chat_messages
CREATE TABLE IF NOT EXISTS anon_clinical.chat_messages (
                message_id TEXT PRIMARY KEY,
                client_message_id TEXT UNIQUE NOT NULL,
                session_id TEXT NOT NULL,
                role TEXT NOT NULL,
                text TEXT NOT NULL,
                reply_type TEXT DEFAULT 'supportive_chat',
                quick_replies_json TEXT DEFAULT '[]',
                suggested_action TEXT,
                provider_badge TEXT,
                response_cache_json TEXT,
                created_at TEXT NOT NULL
            );

-- Table: anon_clinical.chat_sessions
CREATE TABLE IF NOT EXISTS anon_clinical.chat_sessions (
                session_id TEXT PRIMARY KEY,
                subject_id TEXT NOT NULL,
                title TEXT NOT NULL,
                started_at TEXT NOT NULL
            );

-- Table: anon_clinical.consents
CREATE TABLE IF NOT EXISTS anon_clinical.consents (
                consent_id TEXT PRIMARY KEY,
                subject_id TEXT NOT NULL,
                purpose TEXT NOT NULL,
                version TEXT NOT NULL DEFAULT 'v1.0-2026',
                decision TEXT NOT NULL,
                created_at TEXT NOT NULL
            );

-- Table: identity_vault.counseling_requests
CREATE TABLE IF NOT EXISTS identity_vault.counseling_requests (
                request_id TEXT PRIMARY KEY,
                idempotency_key TEXT UNIQUE NOT NULL,
                unit_name TEXT NOT NULL,
                counselor_id TEXT NOT NULL,
                counselor_name TEXT NOT NULL,
                slot_time TEXT NOT NULL,
                consultation_mode TEXT DEFAULT 'Trực tiếp tại phòng',
                contact_info TEXT NOT NULL,
                student_note TEXT DEFAULT '',
                counselor_note TEXT DEFAULT '',
                requester_token_hash TEXT DEFAULT '',
                consent_id TEXT NOT NULL,
                status TEXT NOT NULL DEFAULT 'pending',
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

-- Table: identity_vault.counselor_slots
CREATE TABLE IF NOT EXISTS identity_vault.counselor_slots (
                slot_id TEXT PRIMARY KEY,
                counselor_id TEXT NOT NULL,
                counselor_name TEXT NOT NULL,
                unit_name TEXT NOT NULL,
                slot_label TEXT NOT NULL,
                consultation_mode TEXT DEFAULT 'Trực tiếp tại phòng',
                is_available INTEGER DEFAULT 1,
                updated_at TEXT NOT NULL
            );

-- Table: identity_vault.crisis_alerts
CREATE TABLE IF NOT EXISTS identity_vault.crisis_alerts (
                    alert_id TEXT PRIMARY KEY,
                    case_code TEXT UNIQUE NOT NULL,
                    source TEXT NOT NULL,
                    risk_level TEXT NOT NULL,
                    share_mode TEXT NOT NULL,
                    status TEXT NOT NULL DEFAULT 'open',
                    faculty TEXT DEFAULT 'UNKNOWN',
                    academic_year TEXT DEFAULT 'UNKNOWN',
                    summary_reason TEXT NOT NULL,
                    contact_info TEXT,
                    assigned_counselor_id TEXT,
                    counselor_note TEXT DEFAULT '',
                    created_at TEXT NOT NULL,
                    updated_at TEXT NOT NULL
                );

-- Table: anon_clinical.emergency_preferences
CREATE TABLE IF NOT EXISTS anon_clinical.emergency_preferences (
                    subject_id TEXT PRIMARY KEY,
                    share_mode TEXT NOT NULL DEFAULT 'anonymous_code',
                    emergency_contact TEXT DEFAULT '',
                    consent_id TEXT DEFAULT '',
                    updated_at TEXT NOT NULL
                );

-- Table: anon_clinical.guest_sessions
CREATE TABLE IF NOT EXISTS anon_clinical.guest_sessions (
                guest_id TEXT PRIMARY KEY,
                subject_id TEXT UNIQUE NOT NULL,
                companion_nickname TEXT DEFAULT 'MindCheck',
                user_pronoun TEXT DEFAULT 'bạn',
                ai_pronoun TEXT DEFAULT 'mình',
                ai_tone TEXT DEFAULT 'ấm áp, gần gũi',
                notif_enabled INTEGER DEFAULT 1,
                reminder_time TEXT DEFAULT '20:00',
                quiet_hours TEXT DEFAULT '22:00 - 07:00',
                hide_sensitive_lockscreen INTEGER DEFAULT 1,
                created_at TEXT NOT NULL
            );

-- Table: identity_vault.knowledge_articles
CREATE TABLE IF NOT EXISTS identity_vault.knowledge_articles (
                id TEXT PRIMARY KEY,
                title TEXT NOT NULL,
                category TEXT NOT NULL,
                summary TEXT NOT NULL,
                content TEXT NOT NULL,
                verified_source TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

-- Table: anon_clinical.memory_proposals
CREATE TABLE IF NOT EXISTS anon_clinical.memory_proposals (
                proposal_id TEXT PRIMARY KEY,
                subject_id TEXT NOT NULL,
                source_message_id TEXT NOT NULL,
                candidate_text TEXT NOT NULL,
                status TEXT NOT NULL DEFAULT 'proposed',
                created_at TEXT NOT NULL
            );

-- Table: anon_clinical.mood_entries
CREATE TABLE IF NOT EXISTS anon_clinical.mood_entries (
                entry_id TEXT PRIMARY KEY,
                subject_id TEXT NOT NULL,
                mood_choice TEXT NOT NULL,
                mood_level INTEGER NOT NULL,
                optional_note TEXT DEFAULT '',
                recorded_at TEXT NOT NULL
            );

-- Table: identity_vault.safety_hotlines
CREATE TABLE IF NOT EXISTS identity_vault.safety_hotlines (
                hotline_id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                phone TEXT NOT NULL,
                description TEXT NOT NULL,
                hours TEXT DEFAULT '24/7',
                is_verified INTEGER DEFAULT 1,
                updated_at TEXT NOT NULL
            );

-- Table: anon_clinical.screening_sessions
CREATE TABLE IF NOT EXISTS anon_clinical.screening_sessions (
                session_id TEXT PRIMARY KEY,
                subject_id TEXT NOT NULL,
                tool_id TEXT NOT NULL,
                consent_id TEXT NOT NULL,
                status TEXT NOT NULL DEFAULT 'in_progress',
                answers_json TEXT DEFAULT '[]',
                score INTEGER,
                max_score INTEGER,
                level_label TEXT,
                interpretation TEXT,
                requires_attention INTEGER DEFAULT 0,
                faculty TEXT DEFAULT 'CNTT',
                academic_year TEXT DEFAULT 'Nam_2',
                demo_flag INTEGER DEFAULT 0,
                created_at TEXT NOT NULL,
                completed_at TEXT
            );

-- Table: identity_vault.staff_accounts
CREATE TABLE IF NOT EXISTS identity_vault.staff_accounts (
                staff_id TEXT PRIMARY KEY,
                role TEXT NOT NULL,
                display_name TEXT NOT NULL,
                unit_name TEXT DEFAULT 'Phòng Công tác Sinh viên & Tư vấn',
                is_active INTEGER DEFAULT 1,
                password_hash TEXT NOT NULL,
                created_at TEXT NOT NULL
            );

-- Table: identity_vault.user_accounts
CREATE TABLE IF NOT EXISTS identity_vault.user_accounts (
                user_id TEXT PRIMARY KEY,
                email TEXT UNIQUE NOT NULL,
                password_hash TEXT NOT NULL,
                full_name TEXT DEFAULT '',
                faculty TEXT DEFAULT 'CNTT',
                academic_year TEXT DEFAULT 'Nam_2',
                linked_guest_id TEXT,
                created_at TEXT NOT NULL
            );

-- Table: identity_vault.calendar_integrations
CREATE TABLE IF NOT EXISTS identity_vault.calendar_integrations (
                user_id TEXT PRIMARY KEY,
                provider TEXT NOT NULL DEFAULT 'sandbox',
                calendar_email TEXT DEFAULT '',
                encrypted_access_token TEXT DEFAULT '',
                encrypted_refresh_token TEXT DEFAULT '',
                token_expiry TEXT DEFAULT '',
                scopes TEXT DEFAULT '',
                sync_status TEXT NOT NULL DEFAULT 'sandbox_active',
                consent_id TEXT NOT NULL,
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

-- Table: identity_vault.student_schedule_events
CREATE TABLE IF NOT EXISTS identity_vault.student_schedule_events (
                event_id TEXT PRIMARY KEY,
                user_id TEXT NOT NULL,
                proposal_id TEXT DEFAULT '',
                title TEXT NOT NULL,
                category TEXT NOT NULL DEFAULT 'study',
                start_time TEXT NOT NULL,
                end_time TEXT NOT NULL,
                reminder_minutes INTEGER NOT NULL DEFAULT 30,
                notes TEXT DEFAULT '',
                sync_mode TEXT NOT NULL DEFAULT 'sandbox',
                external_event_id TEXT DEFAULT '',
                google_calendar_deeplink TEXT DEFAULT '',
                status TEXT NOT NULL DEFAULT 'scheduled',
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

-- Table: anon_clinical.passive_mood_assessments
CREATE TABLE IF NOT EXISTS anon_clinical.passive_mood_assessments (
                assessment_id TEXT PRIMARY KEY,
                subject_id TEXT NOT NULL,
                session_id TEXT DEFAULT '',
                window_days INTEGER NOT NULL DEFAULT 14,
                signal_turns_count INTEGER NOT NULL DEFAULT 0,
                phq9_est INTEGER NOT NULL DEFAULT 0,
                phq9_level TEXT NOT NULL DEFAULT 'minimal',
                gad7_est INTEGER NOT NULL DEFAULT 0,
                gad7_level TEXT NOT NULL DEFAULT 'minimal',
                dass21_depression_est INTEGER NOT NULL DEFAULT 0,
                dass21_depression_level TEXT NOT NULL DEFAULT 'normal',
                dass21_anxiety_est INTEGER NOT NULL DEFAULT 0,
                dass21_anxiety_level TEXT NOT NULL DEFAULT 'normal',
                dass21_stress_est INTEGER NOT NULL DEFAULT 0,
                dass21_stress_level TEXT NOT NULL DEFAULT 'normal',
                confidence TEXT NOT NULL DEFAULT 'low',
                detected_signals_json TEXT NOT NULL DEFAULT '[]',
                recommended_nudge TEXT NOT NULL DEFAULT 'none',
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

-- Performance Indexes
CREATE INDEX IF NOT EXISTS idx_pg_mood_subject_time ON anon_clinical.mood_entries (subject_id, recorded_at DESC);
CREATE INDEX IF NOT EXISTS idx_pg_screen_fac_status ON anon_clinical.screening_sessions (faculty, academic_year, status);
CREATE INDEX IF NOT EXISTS idx_pg_chat_session_time ON anon_clinical.chat_messages (session_id, created_at);
CREATE INDEX IF NOT EXISTS idx_pg_booking_counselor ON identity_vault.counseling_requests (counselor_id, status);
CREATE INDEX IF NOT EXISTS idx_pg_crisis_status_time ON identity_vault.crisis_alerts (status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_pg_audit_time ON identity_vault.audit_events (timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_pg_schedule_user_start ON identity_vault.student_schedule_events (user_id, start_time ASC);
CREATE INDEX IF NOT EXISTS idx_pg_passive_subject_time ON anon_clinical.passive_mood_assessments (subject_id, updated_at DESC);
