-- ***********************************************************************************************
-- Script Name   : inji_mimoto_schema_docker.sql
-- Description   : Initializes the inji_mimoto database and schema for Docker-based deployment
-- ***********************************************************************************************

\connect postgres;

-- Forzamos drop/crear desde una base distinta
DO
$$
BEGIN
    PERFORM pg_terminate_backend(pid)
    FROM pg_stat_activity
    WHERE datname = 'inji_mimoto';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Could not terminate connections to inji_mimoto';
END
$$;

DROP DATABASE IF EXISTS inji_mimoto;
CREATE DATABASE inji_mimoto;

\connect inji_mimoto;

-- Drop and recreate schema
DROP SCHEMA IF EXISTS mimoto CASCADE;
CREATE SCHEMA mimoto AUTHORIZATION postgres;
ALTER DATABASE inji_mimoto SET search_path TO mimoto,pg_catalog,public;

-- ***********************************************************************************************
-- KEYMANAGER TABLES
-- ***********************************************************************************************

CREATE TABLE mimoto.key_alias(
    id character varying(36) NOT NULL,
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
    CONSTRAINT pk_keymals_id PRIMARY KEY (id),
    CONSTRAINT uni_ident_const UNIQUE (uni_ident)
);

CREATE TABLE mimoto.key_policy_def(
    app_id character varying(36) NOT NULL,
    key_validity_duration smallint,
    is_active boolean NOT NULL,
    pre_expire_days smallint,
    access_allowed character varying(1024),
    cr_by character varying(256) NOT NULL,
    cr_dtimes timestamp NOT NULL,
    upd_by character varying(256),
    upd_dtimes timestamp,
    is_deleted boolean DEFAULT FALSE,
    del_dtimes timestamp,
    CONSTRAINT pk_keypdef_id PRIMARY KEY (app_id)
);

CREATE TABLE mimoto.key_store(
    id character varying(36) NOT NULL,
    master_key character varying(36) NOT NULL,
    private_key character varying(2500) NOT NULL,
    certificate_data character varying NOT NULL,
    cr_by character varying(256) NOT NULL,
    cr_dtimes timestamp NOT NULL,
    upd_by character varying(256),
    upd_dtimes timestamp,
    is_deleted boolean DEFAULT FALSE,
    del_dtimes timestamp,
    CONSTRAINT pk_keystr_id PRIMARY KEY (id)
);

CREATE TABLE mimoto.ca_cert_store(
    cert_id character varying(36) NOT NULL,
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
    CONSTRAINT pk_cacs_id PRIMARY KEY (cert_id),
    CONSTRAINT cert_thumbprint_unique UNIQUE (cert_thumbprint,partner_domain)
);

-- ***********************************************************************************************
-- USER METADATA & WALLET TABLES
-- ***********************************************************************************************

CREATE TABLE mimoto.user_metadata (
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

CREATE TABLE mimoto.wallet (
    id character varying(36) PRIMARY KEY,
    user_id character varying(36) NOT NULL,
    wallet_key TEXT NOT NULL,
    wallet_metadata JSONB NOT NULL,
    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now(),
    CONSTRAINT fk_user_id FOREIGN KEY (user_id) REFERENCES mimoto.user_metadata (id) ON DELETE CASCADE
);

CREATE TABLE mimoto.verifiable_credentials (
    id character varying(36) PRIMARY KEY,
    wallet_id character varying(36) NOT NULL,
    credential TEXT NOT NULL,
    credential_metadata JSONB NOT NULL,
    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now(),
    CONSTRAINT fk_wallet_id FOREIGN KEY (wallet_id) REFERENCES mimoto.wallet (id) ON DELETE CASCADE
);

CREATE TABLE mimoto.proof_signing_key (
    id character varying(36) PRIMARY KEY,
    wallet_id character varying(36) NOT NULL,
    public_key TEXT NOT NULL,
    secret_key TEXT NOT NULL,
    key_metadata JSONB NOT NULL,
    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now(),
    CONSTRAINT fk_wallet_id FOREIGN KEY (wallet_id) REFERENCES mimoto.wallet (id) ON DELETE CASCADE
);

-- ***********************************************************************************************
-- INITIAL DATA
-- ***********************************************************************************************

INSERT INTO mimoto.key_policy_def(
    app_id, key_validity_duration, pre_expire_days, access_allowed,
    is_active, cr_by, cr_dtimes
) VALUES
    ('ROOT', 2920, 1125, 'NA', true, 'mosipadmin', now()),
    ('BASE', 1095, 60, 'NA', true, 'mosipadmin', now()),
    ('MIMOTO', 1095, 60, 'NA', true, 'mosipadmin', now());