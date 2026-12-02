-- Idempotent schema. Applied automatically by `server` (AUTO_MIGRATE=true) and by `seed`.
CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE TABLE IF NOT EXISTS categories (
    id   smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    slug text NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9-]{1,32}$'),
    name text NOT NULL CHECK (char_length(name) BETWEEN 1 AND 64)
);

CREATE TABLE IF NOT EXISTS bios (
    id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_id smallint    NOT NULL REFERENCES categories (id),
    code        text        NOT NULL CHECK (char_length(code)  BETWEEN 1 AND 400),
    plain       text        NOT NULL CHECK (char_length(plain) BETWEEN 1 AND 200),
    length      smallint    NOT NULL CHECK (length > 0),
    -- md5 of the code: cheap uniqueness guarantee (no duplicate bios, ever)
    code_hash   text GENERATED ALWAYS AS (md5(code)) STORED,
    created_at  timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT bios_code_hash_uq UNIQUE (code_hash)
);

-- Keyset pagination inside a category: WHERE category_id = $1 AND id > $2 ORDER BY id
CREATE INDEX IF NOT EXISTS bios_category_id_idx ON bios (category_id, id);
-- Instant substring search (ILIKE '%term%') on the colour-free text
CREATE INDEX IF NOT EXISTS bios_plain_trgm_idx ON bios USING gin (plain gin_trgm_ops);
