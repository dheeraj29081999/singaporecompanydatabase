-- === Provenance of every attribute ===
CREATE TABLE IF NOT EXISTS source (
  source_id   SERIAL PRIMARY KEY,
  name        TEXT NOT NULL,   -- e.g. 'ACRA', 'Company Website', 'SGX', 'LLM'
  url         TEXT
);

-- === Core company (with per-attribute source tracking) ===
CREATE TABLE IF NOT EXISTS company (
  company_id                BIGSERIAL PRIMARY KEY,
  uen                       TEXT UNIQUE,                 -- Unique Entity Number
  uen_source_id             INT REFERENCES source(source_id),
  company_name              TEXT NOT NULL,
  company_name_source_id    INT REFERENCES source(source_id),
  hq_country                TEXT,                        -- e.g., 'SG'
  hq_country_source_id      INT REFERENCES source(source_id),
  founding_year             INT,
  founding_year_source_id   INT REFERENCES source(source_id)
);

-- === Website ===
CREATE TABLE IF NOT EXISTS website (
  website_id   BIGSERIAL PRIMARY KEY,
  company_id   BIGINT REFERENCES company(company_id) ON DELETE CASCADE,
  url          TEXT NOT NULL,
  source_id    INT REFERENCES source(source_id),
  observed_at  TIMESTAMPTZ DEFAULT now()
);
CREATE INDEX IF NOT EXISTS ix_website_company    ON website(company_id);
CREATE INDEX IF NOT EXISTS ix_website_url_lower  ON website((lower(url)));

-- === Socials ===
CREATE TABLE IF NOT EXISTS social_profile (
  company_id   BIGINT REFERENCES company(company_id) ON DELETE CASCADE,
  platform     TEXT CHECK (platform IN ('linkedin','facebook','instagram')) NOT NULL,
  url          TEXT NOT NULL,
  source_id    INT REFERENCES source(source_id),
  observed_at  TIMESTAMPTZ DEFAULT now(),
  PRIMARY KEY (company_id, platform)
);

-- === Listing (is_it_delisted, stock_exchange_code) ===
CREATE TABLE IF NOT EXISTS listing (
  company_id          BIGINT REFERENCES company(company_id) ON DELETE CASCADE,
  stock_exchange_code TEXT NOT NULL,         -- e.g., 'SGX'
  is_it_delisted      BOOLEAN,
  source_id           INT REFERENCES source(source_id),
  observed_at         TIMESTAMPTZ DEFAULT now(),
  PRIMARY KEY (company_id, stock_exchange_code)
);

-- === Metrics (employees, company_size, revenue, locations_sg) ===
CREATE TABLE IF NOT EXISTS company_metric (
  company_id   BIGINT REFERENCES company(company_id) ON DELETE CASCADE,
  metric_type  TEXT CHECK (metric_type IN ('employees','company_size','revenue','locations_sg')) NOT NULL,
  value_num    NUMERIC,     -- employees/revenue/locations_sg
  value_text   TEXT,        -- company_size (Small/Medium/Large)
  currency     CHAR(3),     -- when metric_type='revenue' (e.g., 'SGD')
  year         INT,         -- observation year
  source_id    INT REFERENCES source(source_id),
  observed_at  TIMESTAMPTZ DEFAULT now(),
  PRIMARY KEY (company_id, metric_type, COALESCE(year,0), COALESCE(source_id,0))
);
CREATE INDEX IF NOT EXISTS ix_metric_type ON company_metric(metric_type);

-- === Contacts (email/phone) ===
CREATE TABLE IF NOT EXISTS contact (
  contact_id    BIGSERIAL PRIMARY KEY,
  company_id    BIGINT REFERENCES company(company_id) ON DELETE CASCADE,
  contact_email TEXT,
  contact_phone TEXT,
  source_id     INT REFERENCES source(source_id),
  observed_at   TIMESTAMPTZ DEFAULT now()
);
CREATE INDEX IF NOT EXISTS ix_contact_company ON contact(company_id);

-- === Industry ===
CREATE TABLE IF NOT EXISTS industry (
  company_id   BIGINT REFERENCES company(company_id) ON DELETE CASCADE,
  industry     TEXT NOT NULL,
  source_id    INT REFERENCES source(source_id),
  observed_at  TIMESTAMPTZ DEFAULT now(),
  PRIMARY KEY (company_id, industry, COALESCE(source_id,0))
);

-- === Offerings (products/services) ===
CREATE TABLE IF NOT EXISTS offering (
  offering_id  BIGSERIAL PRIMARY KEY,
  company_id   BIGINT REFERENCES company(company_id) ON DELETE CASCADE,
  type         TEXT CHECK (type IN ('product','service')) NOT NULL,
  value        TEXT NOT NULL,
  source_id    INT REFERENCES source(source_id),
  observed_at  TIMESTAMPTZ DEFAULT now()
);
CREATE INDEX IF NOT EXISTS ix_offering_company ON offering(company_id);

-- === Keywords ===
CREATE TABLE IF NOT EXISTS keyword (
  company_id   BIGINT REFERENCES company(company_id) ON DELETE CASCADE,
  keyword      TEXT NOT NULL,
  source_id    INT REFERENCES source(source_id),
  observed_at  TIMESTAMPTZ DEFAULT now(),
  PRIMARY KEY (company_id, keyword, COALESCE(source_id,0))
);
CREATE INDEX IF NOT EXISTS ix_keyword_company ON keyword(company_id);
CREATE INDEX IF NOT EXISTS ix_social_company  ON social_profile(company_id);
CREATE INDEX IF NOT EXISTS ix_listing_company ON listing(company_id);

-- ==== FIX: create company_metric with surrogate PK + unique expression index ====
CREATE TABLE IF NOT EXISTS company_metric (
  metric_id    BIGSERIAL PRIMARY KEY,
  company_id   BIGINT REFERENCES company(company_id) ON DELETE CASCADE,
  metric_type  TEXT CHECK (metric_type IN ('employees','company_size','revenue','locations_sg')) NOT NULL,
  value_num    NUMERIC,     -- employees/revenue/locations_sg
  value_text   TEXT,        -- company_size (Small/Medium/Large)
  currency     CHAR(3),     -- when metric_type='revenue' (e.g., 'SGD')
  year         INT,         -- observation year
  source_id    INT REFERENCES source(source_id),
  observed_at  TIMESTAMPTZ DEFAULT now()
);

-- useful filter index
CREATE INDEX IF NOT EXISTS ix_metric_type ON company_metric(metric_type);

-- prevent duplicates logically (expression unique index is allowed)
CREATE UNIQUE INDEX IF NOT EXISTS ux_company_metric_unique
  ON company_metric (company_id, metric_type, COALESCE(year,0), COALESCE(source_id,0));



-- ==== FIX: create industry with surrogate PK + unique expression index ====
CREATE TABLE IF NOT EXISTS industry (
  industry_id  BIGSERIAL PRIMARY KEY,
  company_id   BIGINT REFERENCES company(company_id) ON DELETE CASCADE,
  industry     TEXT NOT NULL,
  source_id    INT REFERENCES source(source_id),
  observed_at  TIMESTAMPTZ DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_industry_unique
  ON industry (company_id, industry, COALESCE(source_id,0));

CREATE INDEX IF NOT EXISTS ix_industry_company ON industry(company_id);



-- ==== FIX: create keyword with surrogate PK + unique expression index ====
CREATE TABLE IF NOT EXISTS keyword (
  keyword_id   BIGSERIAL PRIMARY KEY,
  company_id   BIGINT REFERENCES company(company_id) ON DELETE CASCADE,
  keyword      TEXT NOT NULL,
  source_id    INT REFERENCES source(source_id),
  observed_at  TIMESTAMPTZ DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_keyword_unique
  ON keyword (company_id, keyword, COALESCE(source_id,0));

CREATE INDEX IF NOT EXISTS ix_keyword_company ON keyword(company_id);

