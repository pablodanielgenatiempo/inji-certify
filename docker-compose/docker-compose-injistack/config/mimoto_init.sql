-- ============================================
--   MIMOTO INIT SCRIPT - DOCKER SAFE VERSION
-- ============================================

DO
$$
BEGIN
   IF NOT EXISTS (SELECT FROM pg_database WHERE datname = 'inji_mimoto') THEN
      EXECUTE 'CREATE DATABASE inji_mimoto
               ENCODING = ''UTF8''
               LC_COLLATE = ''en_US.UTF-8''
               LC_CTYPE = ''en_US.UTF-8''
               TEMPLATE = template0
               OWNER = postgres';
   END IF;
END
$$ LANGUAGE plpgsql;

-- Conectarse manualmente dentro del mismo script:
\connect inji_mimoto postgres

-- Crear el schema desde cero
DROP SCHEMA IF EXISTS mimoto CASCADE;
CREATE SCHEMA mimoto AUTHORIZATION postgres;
SET search_path TO mimoto,public;

-- ==================================================
--   TABLES
-- ==================================================

DROP TABLE IF EXISTS mimoto.key_alias CASCADE;
CREATE TABLE mimoto.key_alias (
    id character varying(36) PRIMARY KEY,
    app_id character varying(36) NOT NULL,
    ref_id character varying(128),
    key_gen_dtimes timestamp,
    key_expire_dtimes timestamp,
    status_code character varying(36),
    lang_code character varying(3),
    cr_by character varying(256) NOT NULL,
    cr_dtimes timestamp NOT NULL,
    upd_by character varying(256),
    upd_dtimes timestamp,
    is_deleted boolean DEFAULT FALSE,
    del_dtimes timestamp,
    cert_thumbprint character varying(100),
    uni_ident character varying(50),
    CONSTRAINT uni_ident_const UNIQUE (uni_ident)
);

DROP TABLE IF EXISTS mimoto.key_policy_def CASCADE;
CREATE TABLE mimoto.key_policy_def (
    app_id character varying(36) PRIMARY KEY,
    key_validity_duration smallint,
    is_active boolean NOT NULL,
    pre_expire_days smallint,
    access_allowed character varying(1024),
    cr_by character varying(256) NOT NULL,
    cr_dtimes timestamp NOT NULL,
    upd_by character varying(256),
    upd_dtimes timestamp,
    is_deleted boolean DEFAULT FALSE,
    del_dtimes timestamp
);

DROP TABLE IF EXISTS mimoto.key_store CASCADE;
CREATE TABLE mimoto.key_store (
    id character varying(36) PRIMARY KEY,
    master_key character varying(36) NOT NULL,
    private_key character varying(2500) NOT NULL,
    certificate_data character varying NOT NULL,
    cr_by character varying(256) NOT NULL,
    cr_dtimes timestamp NOT NULL,
    upd_by character varying(256),
    upd_dtimes timestamp,
    is_deleted boolean DEFAULT FALSE,
    del_dtimes timestamp
);

DROP TABLE IF EXISTS mimoto.ca_cert_store CASCADE;
CREATE TABLE mimoto.ca_cert_store (
    cert_id character varying(36) PRIMARY KEY,
    cert_subject character varying(500) NOT NULL,
    cert_issuer character varying(500) NOT NULL,
    issuer_id character varying(36) NOT NULL,
    cert_not_before timestamp,
    cert_not_after timestamp,
    crl_uri character varying(120),
    cert_data character varying,
    cert_thumbprint character varying(100),
    cert_serial_no character varying(50),
    partner_domain character varying(36),
    cr_by character varying(256),
    cr_dtimes timestamp,
    upd_by character varying(256),
    upd_dtimes timestamp,
    is_deleted boolean DEFAULT FALSE,
    del_dtimes timestamp,
    ca_cert_type character varying(25),
    CONSTRAINT cert_thumbprint_unique UNIQUE (cert_thumbprint,partner_domain)
);

DROP TABLE IF EXISTS user_metadata CASCADE;
CREATE TABLE user_metadata (
    id character varying(36) PRIMARY KEY,
    provider_subject_id character varying(255) NOT NULL,
    identity_provider character varying(255) NOT NULL,
    display_name TEXT NOT NULL,
    profile_picture_url TEXT,
    phone_number TEXT,
    email TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now()
);

DROP TABLE IF EXISTS wallet CASCADE;
CREATE TABLE wallet (
    id character varying(36) PRIMARY KEY,
    user_id character varying(36) NOT NULL,
    wallet_key TEXT NOT NULL,
    wallet_metadata JSONB NOT NULL,
    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now(),
    CONSTRAINT fk_user_id FOREIGN KEY (user_id) REFERENCES user_metadata (id) ON DELETE CASCADE
);

DROP TABLE IF EXISTS verifiable_credentials CASCADE;
CREATE TABLE verifiable_credentials (
    id character varying(36) PRIMARY KEY,
    wallet_id character varying(36) NOT NULL,
    credential TEXT NOT NULL,
    credential_metadata JSONB NOT NULL,
    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now(),
    CONSTRAINT fk_wallet_id FOREIGN KEY (wallet_id) REFERENCES wallet (id) ON DELETE CASCADE
);

DROP TABLE IF EXISTS proof_signing_key CASCADE;
CREATE TABLE proof_signing_key (
    id character varying(36) PRIMARY KEY,
    wallet_id character varying(36) NOT NULL,
    public_key TEXT NOT NULL,
    secret_key TEXT NOT NULL,
    key_metadata JSONB NOT NULL,
    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now(),
    CONSTRAINT fk_wallet_id FOREIGN KEY (wallet_id) REFERENCES wallet (id) ON DELETE CASCADE
);

-- ==================================================
--   DEFAULT DATA
-- ==================================================
INSERT INTO mimoto.key_policy_def(APP_ID,KEY_VALIDITY_DURATION,PRE_EXPIRE_DAYS,ACCESS_ALLOWED,IS_ACTIVE,CR_BY,CR_DTIMES)
VALUES ('ROOT', 2920, 1125, 'NA', true, 'mosipadmin', now()),
       ('BASE', 1095, 60, 'NA', true, 'mosipadmin', now()),
       ('MIMOTO', 1095, 60, 'NA', true, 'mosipadmin', now());
